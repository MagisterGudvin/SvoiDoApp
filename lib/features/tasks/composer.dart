import 'package:flutter/services.dart';
import 'package:svoido/features/tasks/paste.dart';
import 'package:svoido/features/tasks/smart_input.dart';
import 'package:svoido/features/tasks/input_settings.dart';
import 'package:svoido/features/tasks/schedule_picker.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:svoido/app/common.dart';
import 'package:svoido/app/design.dart';
import 'package:svoido/app/providers.dart';
import 'package:svoido/features/tasks/task.dart';
import 'package:uuid/uuid.dart';

Color importanceColor(ThemeData theme) => theme.brightness == Brightness.dark
    ? const Color(0xffffc848)
    : const Color(0xff986000);

Future<String?> pickDueDay(BuildContext context, String? current) async {
  final s = context.words, now = DateTime.now();
  final result = await choose(context, s.due, [
    (value: calendarDay(now), label: s.today),
    (
      value: calendarDay(DateTime(now.year, now.month, now.day + 1)),
      label: s.tomorrow,
    ),
    (
      value: calendarDay(DateTime(now.year, now.month, now.day + 7)),
      label: s.nextWeek,
    ),
    (value: 'pick', label: s.chooseDate),
    (value: '', label: s.noDate),
  ]);
  if (result != 'pick' || !context.mounted) return result;
  final first = DateTime(1900), last = DateTime(2200, 12, 31);
  final initial = pickerStart(current, now, first, last);
  final value = await showDatePicker(
    context: context,
    initialDate: initial,
    firstDate: first,
    lastDate: last,
  );
  return value == null ? null : calendarDay(value);
}

String dateLabel(BuildContext context, String day) =>
    MaterialLocalizations.of(context).formatCompactDate(DateTime.parse(day));

Future<String?> pickList(BuildContext context, List<PersonalList> lists) =>
    choose(context, context.words.chooseList, [
      (value: '', label: context.words.inbox),
      for (final l in lists) (value: l.id, label: l.name),
    ]);

String _draftKey(TaskScope scope, String? listId) =>
    '${scope.name}:${listId ?? ''}';

// Start one read per tap. A fast read can finish before the sheet's first
// frame. A slow read still gates editing so it cannot overwrite new input.
class _DraftRequest {
  _DraftRequest(TaskRepository repo, String key) {
    ready = AsyncValue.guard(() => repo.readDraft(key)).then((v) => value = v);
  }

  AsyncValue<TaskDraft?>? value;
  late final Future<AsyncValue<TaskDraft?>> ready;
}

Future<void> showComposer(
  BuildContext context, {
  required TaskScope scope,
  String? listId,
  TaskDraft? shared,
}) {
  final composer = QuickTaskComposer._(
    shared == null
        ? _DraftRequest(
            ProviderScope.containerOf(
              context,
              listen: false,
            ).read(tasksProvider),
            _draftKey(scope, listId),
          )
        : null,
    scope: scope,
    listId: listId,
    shared: shared,
  );
  return showModalBottomSheet<void>(
    context: context,
    sheetAnimationStyle: SvoiDoDesign.sheetMotion(context),
    isScrollControlled: true,
    useSafeArea: true,
    isDismissible: false,
    enableDrag: false,
    showDragHandle: false,
    builder: (_) => composer,
  );
}

class QuickTaskComposer extends ConsumerStatefulWidget {
  const QuickTaskComposer._(
    this._initial, {
    required this.scope,
    this.listId,
    this.shared,
  });
  final _DraftRequest? _initial;
  final TaskDraft? shared;
  final TaskScope scope;
  final String? listId;
  @override
  ConsumerState<QuickTaskComposer> createState() => _ComposerState();
}

class _ComposerState extends ConsumerState<QuickTaskComposer> {
  final title = TextEditingController(),
      note = TextEditingController(),
      focus = FocusNode();
  late String? listId = widget.listId;
  late bool important = widget.scope == TaskScope.important,
      day = widget.scope == TaskScope.day;
  String? due, reminder, recurrence;
  String id = const Uuid().v4();
  bool busy = false, noteOpen = false, changes = false;
  bool get dirty =>
      title.text.trim().isNotEmpty || note.text.isNotEmpty || changes;
  String get scopeKey => _draftKey(widget.scope, widget.listId);
  late final repo = ref.read(tasksProvider);
  bool loading = true, failed = false;
  Future<void> pending = Future.value();
  int revision = 0;

  @override
  void initState() {
    super.initState();
    final shared = widget.shared;
    if (shared != null) {
      title.text = shared.title;
      note.text = shared.note;
      noteOpen = shared.note.isNotEmpty;
      loading = false;
    } else {
      restore(widget._initial!);
    }
  }

  Future<void> restore(_DraftRequest request) async {
    try {
      final draft = (request.value ?? await request.ready).requireValue;
      if (!mounted) return;
      if (draft != null) {
        title.text = draft.title;
        note.text = draft.note;
        noteOpen = draft.note.isNotEmpty;
        listId = draft.listId;
        important = draft.important;
        due = draft.dueDay;
        reminder = draft.reminder;
        recurrence = draft.recurrence;
        day = draft.myDay != null;
        changes = true;
      }
      setState(() {
        loading = false;
        failed = false;
      });
    } catch (_) {
      if (mounted) setState(() => failed = true);
    }
  }

  void change([VoidCallback? update]) {
    if (update != null) setState(update);
    if (widget.shared != null) return;
    final version = ++revision;
    final draft = dirty ? confirmedDraft() : null;
    final key = scopeKey;
    pending = pending.then((_) async {
      if (version != revision) return;
      try {
        await repo.saveDraft(key, draft);
        if (mounted && failed) setState(() => failed = false);
      } catch (_) {
        if (mounted) setState(() => failed = true);
      }
    });
  }

  @override
  void dispose() {
    title.dispose();
    note.dispose();
    focus.dispose();
    super.dispose();
  }

  Future<void> close({bool discard = false}) async {
    if (busy) return;
    if (discard && !await confirmDiscard(context)) return;
    if (!mounted) return;
    FocusScope.of(context).focusedChild?.unfocus();
    setState(() => busy = true);
    await pending;
    if (!mounted) return;
    if (widget.shared == null && (discard || failed)) {
      final ok = await saveAction(
        context,
        () => repo.saveDraft(
          scopeKey,
          discard || !dirty ? null : confirmedDraft(),
        ),
      );
      if (!ok) {
        if (mounted) setState(() => busy = false);
        return;
      }
    }
    if (!mounted) return;
    Navigator.pop(context);
  }

  Future<void> paste(String raw, {bool shared = false}) async {
    if (!mounted || busy) return;
    final lists = ref.read(listsProvider).asData?.value ?? <PersonalList>[];
    if (listId != null && !lists.any((l) => l.id == listId)) return;
    setState(() => busy = true);
    try {
      final plan = await previewPaste(
        context,
        raw,
        shared
            ? TaskDraft(
                title: title.text,
                listId: listId,
                important: important,
                dueDay: due,
                reminder: reminder,
                recurrence: recurrence,
              )
            : confirmedDraft(),
        lists,
        ref.read(inputOption('smart')).asData?.value ?? true,
        times: ref.read(suggestedTimes).asData?.value ?? defaultTimes,
      );
      if (plan == null || !mounted) return;
      final times =
          plan.tasks.map((t) => t.reminder).whereType<String>().toList()
            ..sort();
      if (times.isNotEmpty) {
        final valid = await validateReminder(
          context,
          DateTime.parse(times.first),
        );
        if (valid == null || !mounted) return;
      }
      late UndoDelete undo;
      final saved = await saveAction(context, () async {
        undo = await repo.createBatch(plan.tasks, plan.steps);
      });
      if (!saved || !mounted) return;
      final s = context.words;
      showTaskUndo(
        ScaffoldMessenger.of(context),
        '${s.sessionSaved} · ${plan.tasks.length}',
        s.undo,
        s.undoFailed,
        undo,
        icon: Icons.playlist_add_check,
      );
      if (!dirty || shared) Navigator.pop(context);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  DateTime parsedAt = DateTime.now();
  final accepted = <HintType, InputHint>{};

  TaskDraft confirmedDraft() {
    final repeat = accepted[HintType.repeat]?.value.split('@');
    return TaskDraft(
      title: accepted.isEmpty
          ? title.text
          : cleanedTitle(title.text, accepted.values),
      note: note.text,
      listId: accepted[HintType.list]?.value ?? listId,
      important: important || accepted.containsKey(HintType.important),
      dueDay:
          accepted[HintType.due]?.value ?? repeat?.elementAtOrNull(1) ?? due,
      reminder: accepted[HintType.alarm]?.value ?? reminder,
      recurrence: repeat?.first ?? recurrence,
      myDay: day ? calendarDay(DateTime.now()) : null,
    );
  }

  Future<void> submit() async {
    if (busy ||
        title.text.trim().isEmpty ||
        title.text.trim().runes.length > 500) {
      return;
    }
    setState(() => busy = true);
    final confirmed = confirmedDraft();
    if (confirmed.title.trim().isEmpty) {
      setState(() => busy = false);
      focus.requestFocus();
      return;
    }
    if (confirmed.reminder != null) {
      final valid = await validateReminder(
        context,
        DateTime.parse(confirmed.reminder!),
      );
      if (!mounted) return;
      if (valid == null) {
        setState(() => busy = false);
        return;
      }
    }
    if (widget.scope == TaskScope.planned && confirmed.dueDay == null) {
      final choice = await pickDueDay(context, null);
      if (!mounted) return;
      if (choice == null || choice.isEmpty) {
        setState(() => busy = false);
        return;
      }
      // Persist the final picker choice even if creating the task fails.
      change(() {
        due = choice;
        changes = true;
      });
    }
    final draft = confirmedDraft();
    await pending;
    if (!mounted) return;
    final ok = await saveAction(
      context,
      () => widget.shared == null
          ? repo.submitDraft(scopeKey, id, draft)
          : repo.createTask(id, draft),
    );
    if (!mounted) return;
    setState(() {
      busy = false;
      if (ok) {
        failed = false;
        accepted.clear();
        title.clear();
        note.clear();
        id = const Uuid().v4();
        due = null;
        reminder = null;
        recurrence = null;
        listId = (ref.read(inputOption('keepList')).asData?.value ?? true)
            ? draft.listId
            : widget.listId;
        important = widget.scope == TaskScope.important;
        day = widget.scope == TaskScope.day;
        noteOpen = false;
        changes = false;
      }
    });
    if (ok && widget.shared != null) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(context.words.sharedSaved)));
      await close();
    } else if (ok) {
      focus.requestFocus();
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = context.words,
        lists = ref.watch(listsProvider).asData?.value ?? [];
    if (loading) {
      return SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: failed
              ? TextButton(
                  onPressed: () {
                    if (!failed) return;
                    setState(() => failed = false);
                    restore(_DraftRequest(repo, scopeKey));
                  },
                  child: Text(s.retry),
                )
              : const LinearProgressIndicator(),
        ),
      );
    }
    ref.watch(inputOption('keepList'));
    final times = ref.watch(suggestedTimes).asData?.value ?? defaultTimes;
    final smart = ref.watch(inputOption('smart')).asData?.value ?? true;
    final name =
        lists.where((l) => l.id == listId).firstOrNull?.name ??
        (listId == null ? s.inbox : s.notFound);
    final theme = Theme.of(context);
    // The text fields paint their own edits. Refresh the tools only when a
    // command changes state, while still persisting every draft revision.
    (bool, bool, bool) controls() => (
      dirty,
      title.text.trim().isNotEmpty,
      title.text.trim().runes.length > 500,
    );
    final shown = controls();
    void textChanged(String _) {
      if (controls() != shown) setState(() {});
      change();
    }

    return PopScope(
      canPop: !dirty && !busy && !failed,
      onPopInvokedWithResult: (p, _) {
        if (!p) close();
      },
      child: KeyboardInset(
        child: SafeArea(
          top: false,
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(12, 12, 12, 8),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 36,
                  height: 3,
                  margin: const EdgeInsets.only(bottom: 12),
                  decoration: BoxDecoration(
                    color: theme.colorScheme.outlineVariant,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                if (widget.shared != null)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: Text(
                      s.sharePreview,
                      style: theme.textTheme.titleMedium,
                    ),
                  ),
                if (widget.shared != null && note.text.isNotEmpty)
                  TextButton.icon(
                    onPressed: busy
                        ? null
                        : () => paste(
                            '${title.text}\n${note.text}',
                            shared: true,
                          ),
                    icon: const Icon(Icons.playlist_add),
                    label: Text(s.pasteList),
                  ),
                if (failed)
                  Semantics(liveRegion: true, child: Text(s.saveError)),
                Row(
                  spacing: SvoiDoDesign.compactGap,
                  children: [
                    if (widget.shared == null)
                      SizedBox.square(
                        dimension: SvoiDoDesign.tapSize,
                        child: dirty
                            ? IconButton(
                                tooltip: s.discard,
                                icon: const Icon(Icons.delete_outline),
                                onPressed: busy
                                    ? null
                                    : () => close(discard: true),
                              )
                            : Icon(
                                Icons.add_rounded,
                                color: theme.colorScheme.primary,
                                size: 26,
                              ),
                      ),
                    Expanded(
                      child: TextField(
                        controller: title,
                        focusNode: focus,
                        autofocus: true,
                        maxLength: 500,
                        minLines: 1,
                        maxLines: 2,
                        inputFormatters: [
                          TextInputFormatter.withFunction((oldValue, newValue) {
                            if (!newValue.text.contains('\n') &&
                                !newValue.text.contains('\r')) {
                              return newValue;
                            }
                            final lines = pasteLines(newValue.text);
                            if (lines.length < 2) {
                              return newValue.copyWith(
                                text: newValue.text.replaceAll(
                                  RegExp(r'[\r\n]+'),
                                  ' ',
                                ),
                                selection: const TextSelection.collapsed(
                                  offset: -1,
                                ),
                              );
                            }
                            WidgetsBinding.instance.addPostFrameCallback(
                              (_) => paste(newValue.text),
                            );
                            WidgetsBinding.instance.scheduleFrame();
                            return oldValue;
                          }),
                        ],
                        enabled: !busy,
                        decoration: InputDecoration(
                          hintText: s.taskTitle,
                          errorMaxLines: 4,
                          errorText: shown.$3 ? s.longName : null,
                          counterText: '',
                          isDense: true,
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 12,
                          ),
                        ),
                        textInputAction: TextInputAction.done,
                        onChanged: (value) {
                          accepted.clear();
                          parsedAt = DateTime.now();
                          textChanged(value);
                        },
                        onSubmitted: (_) => submit(),
                      ),
                    ),
                    IconButton.filled(
                      tooltip: s.saveTask,
                      onPressed: busy || shown.$3 || title.text.trim().isEmpty
                          ? null
                          : submit,
                      icon: const Icon(Icons.check_rounded),
                    ),
                  ],
                ),
                if (smart)
                  ValueListenableBuilder<TextEditingValue>(
                    valueListenable: title,
                    builder: (context, value, child) {
                      final hints = smartHints(
                        value.text,
                        parsedAt,
                        lists,
                        times: times,
                        completeLists: true,
                      );
                      if (hints.isEmpty) return const SizedBox.shrink();
                      return Wrap(
                        spacing: 6,
                        children: [
                          for (final hint in hints)
                            FilterChip(
                              selected: accepted[hint.type] == hint,
                              label: Text(switch (hint.type) {
                                HintType.important => s.important,
                                HintType.list =>
                                  lists
                                      .firstWhere((l) => l.id == hint.value)
                                      .name,
                                HintType.due => dateLabel(context, hint.value),
                                HintType.alarm => reminderLabel(
                                  context,
                                  hint.value,
                                ),
                                HintType.repeat => [
                                  repeatLabel(
                                    context,
                                    hint.value.split('@').first,
                                  ),
                                  if (hint.value.contains('@'))
                                    dateLabel(
                                      context,
                                      hint.value.split('@').last,
                                    ),
                                ].join(' · '),
                              }),
                              onSelected: busy
                                  ? null
                                  : (selected) => change(() {
                                      if (selected) {
                                        accepted[hint.type] = hint;
                                      } else {
                                        accepted.remove(hint.type);
                                      }
                                    }),
                            ),
                        ],
                      );
                    },
                  ),
                if (noteOpen)
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: TextField(
                      controller: note,
                      enabled: !busy,
                      maxLines: 2,
                      decoration: InputDecoration(labelText: s.note),
                      onChanged: textChanged,
                    ),
                  ),
                const SizedBox(height: 8),
                Divider(height: 1, color: theme.colorScheme.outlineVariant),
                const SizedBox(height: SvoiDoDesign.compactGap),
                LayoutBuilder(
                  builder: (context, constraints) {
                    final labelSize = theme.textTheme.labelSmall!.fontSize!;
                    final minWidth =
                        MediaQuery.textScalerOf(context).scale(labelSize) * 7;
                    final available = constraints.maxWidth;
                    const gap = SvoiDoDesign.compactGap;
                    final columns = [8, 4, 2, 1].firstWhere(
                      (count) =>
                          available >= minWidth * count + gap * (count - 1),
                      orElse: () => 1,
                    );
                    final width = (available - gap * (columns - 1)) / columns;
                    return Wrap(
                      spacing: gap,
                      runSpacing: gap,
                      children: [
                        _ComposerTool(
                          width: width,
                          icon: Icons.inventory_2_outlined,
                          label: s.list,
                          tooltip: '${s.list} · $name',
                          selected: listId != null,
                          action: busy
                              ? null
                              : () async {
                                  final v = await pickList(context, lists);
                                  if (v != null && mounted) {
                                    change(() {
                                      accepted.remove(HintType.list);
                                      listId = v.isEmpty ? null : v;
                                      changes = true;
                                    });
                                  }
                                },
                        ),
                        _ComposerTool(
                          width: width,
                          icon: Icons.event_outlined,
                          label: s.due,
                          tooltip: due == null
                              ? s.due
                              : dateLabel(context, due!),
                          selected: due != null,
                          action: busy
                              ? null
                              : () async {
                                  final v = await pickDueDay(context, due);
                                  if (v != null && mounted) {
                                    change(() {
                                      accepted.remove(HintType.due);
                                      due = v.isEmpty ? null : v;
                                      changes = true;
                                    });
                                  }
                                },
                        ),
                        _ComposerTool(
                          width: width,
                          selected: reminder != null,
                          icon: Icons.notifications_none,
                          label: reminder == null
                              ? s.reminder
                              : reminderLabel(context, reminder!),
                          action: busy
                              ? null
                              : () async {
                                  final v = await pickReminder(
                                    context,
                                    reminder,
                                  );
                                  if (v != null && mounted) {
                                    change(() {
                                      accepted.remove(HintType.alarm);
                                      reminder = v.isEmpty ? null : v;
                                      changes = true;
                                    });
                                  }
                                },
                        ),
                        _ComposerTool(
                          width: width,
                          selected: recurrence != null,
                          icon: Icons.repeat,
                          label: recurrence == null
                              ? s.repeatTask
                              : repeatLabel(context, recurrence),
                          action: busy
                              ? null
                              : () async {
                                  final v = await pickRepeat(
                                    context,
                                    recurrence,
                                  );
                                  if (v != null && mounted) {
                                    change(() {
                                      accepted.remove(HintType.repeat);
                                      recurrence = v.isEmpty ? null : v;
                                      changes = true;
                                    });
                                  }
                                },
                        ),
                        _ComposerTool(
                          width: width,
                          icon: important
                              ? Icons.star_rounded
                              : Icons.star_border_rounded,
                          label: s.important,
                          selected: important,
                          action: busy
                              ? null
                              : () => change(() {
                                  accepted.remove(HintType.important);
                                  important = !important;
                                  changes = true;
                                }),
                        ),
                        _ComposerTool(
                          width: width,
                          icon: Icons.wb_sunny_outlined,
                          label: s.day,
                          selected: day,
                          action: busy
                              ? null
                              : () => change(() {
                                  day = !day;
                                  changes = true;
                                }),
                        ),
                        _ComposerTool(
                          width: width,
                          icon: Icons.sticky_note_2_outlined,
                          label: s.note,
                          selected: noteOpen || note.text.isNotEmpty,
                          action: busy
                              ? null
                              : () => setState(() => noteOpen = !noteOpen),
                        ),
                        _ComposerTool(
                          width: width,
                          icon: Icons.keyboard_arrow_down_rounded,
                          reserveLabel: widget.shared == null
                              ? s.keepDraft
                              : null,
                          label: widget.shared != null
                              ? s.cancel
                              : dirty
                              ? s.keepDraft
                              : s.close,
                          action: busy ? null : close,
                        ),
                      ],
                    );
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ComposerTool extends StatelessWidget {
  const _ComposerTool({
    required this.width,
    required this.icon,
    required this.label,
    required this.action,
    this.tooltip,
    this.reserveLabel,
    this.selected = false,
  });
  final double width;
  final IconData icon;
  final String label;
  final VoidCallback? action;
  final String? tooltip, reserveLabel;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color = selected
        ? theme.colorScheme.onPrimaryContainer
        : theme.colorScheme.onSurfaceVariant;
    Widget caption(String label) => Text(
      label,
      maxLines: 2,
      textAlign: TextAlign.center,
      overflow: TextOverflow.ellipsis,
      style: theme.textTheme.labelSmall?.copyWith(
        color: color,
        fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
        decoration: TextDecoration.none,
      ),
    );
    return SizedBox(
      width: width,
      child: Tooltip(
        message: tooltip ?? label,
        child: Semantics(
          button: true,
          selected: selected,
          child: Material(
            animationDuration: MediaQuery.disableAnimationsOf(context)
                ? Duration.zero
                : SvoiDoDesign.microDuration,
            color: selected
                ? theme.colorScheme.primaryContainer
                : Colors.transparent,
            borderRadius: SvoiDoDesign.tileRadius,
            child: InkWell(
              onTap: action,
              borderRadius: SvoiDoDesign.tileRadius,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 8),
                child: Column(
                  children: [
                    Icon(icon, size: 22, color: color),
                    const SizedBox(height: 4),
                    if (reserveLabel == null || label == reserveLabel)
                      caption(label)
                    else
                      Stack(
                        alignment: Alignment.topCenter,
                        children: [
                          ExcludeSemantics(
                            child: Opacity(
                              opacity: 0,
                              child: caption(reserveLabel!),
                            ),
                          ),
                          caption(label),
                        ],
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
