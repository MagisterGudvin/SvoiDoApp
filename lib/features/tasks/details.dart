import 'package:svoido/app/glass.dart';
import 'package:svoido/features/tasks/workload.dart';
import 'package:svoido/features/tasks/focus.dart';
import 'package:go_router/go_router.dart';
import 'package:svoido/features/files/file_ui.dart';
import 'package:svoido/features/tasks/schedule_picker.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:svoido/app/common.dart';
import 'package:svoido/app/design.dart';
import 'package:svoido/app/providers.dart';
import 'package:svoido/features/tasks/composer.dart';
import 'package:svoido/features/tasks/task.dart';
import 'package:svoido/features/tasks/completion.dart';
import 'package:svoido/features/tasks/steps_panel.dart';

class TaskEditSession {
  TaskEditSession(this.id, this.onClosed);
  final String id;
  final VoidCallback onClosed;
  final _key = GlobalKey<_EditorState>();

  Future<bool> canLeave() async {
    final editor = _key.currentState;
    if (editor == null) return true;
    if (editor.busy) return false;
    return !editor.dirty || await confirmDiscard(editor.context);
  }

  void requestClose() async {
    if (await canLeave()) onClosed();
  }
}

class TaskDetailsScreen extends ConsumerWidget {
  const TaskDetailsScreen(this.id, {this.session, super.key});
  final TaskEditSession? session;
  final String id;
  @override
  Widget build(BuildContext context, WidgetRef ref) => LoadView(
    value: ref.watch(taskProvider(id)),
    onRetry: () => ref.invalidate(taskProvider(id)),
    data: (item) {
      if (item == null || item.deleted) {
        return Scaffold(
          appBar: AppBar(
            leading: session == null
                ? null
                : BackButton(onPressed: session!.onClosed),
          ),
          body: Center(child: Text(context.words.notFound)),
        );
      }
      return _TaskEditor(
        item,
        session: session,
        key: session?._key ?? ValueKey(item.id),
      );
    },
  );
}

class _TaskEditor extends ConsumerStatefulWidget {
  const _TaskEditor(this.item, {this.session, super.key});
  final TaskEditSession? session;
  final TaskItem item;
  @override
  ConsumerState<_TaskEditor> createState() => _EditorState();
}

class _EditorState extends ConsumerState<_TaskEditor> {
  late TaskItem baseline = widget.item;
  TaskDraft get initial => baseline.draft;
  @override
  void didUpdateWidget(_TaskEditor oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (dirty || busy) return;
    baseline = widget.item;
    if (title.text != initial.title) title.text = initial.title;
    if (note.text != initial.note) note.text = initial.note;
    due = initial.dueDay;
    day = initial.myDay;
    list = initial.listId;
    reminder = initial.reminder;
    recurrence = initial.recurrence;
    important = initial.important;
  }

  late final title = TextEditingController(text: initial.title),
      note = TextEditingController(text: initial.note);
  late String? due = initial.dueDay, day = initial.myDay, list = initial.listId;
  late String? reminder = initial.reminder, recurrence = initial.recurrence;
  late bool important = initial.important;
  bool busy = false, allowPop = false;
  bool get dirty =>
      title.text != initial.title ||
      note.text != initial.note ||
      reminder != initial.reminder ||
      recurrence != initial.recurrence ||
      due != initial.dueDay ||
      day != initial.myDay ||
      list != initial.listId ||
      important != initial.important;
  @override
  void dispose() {
    title.dispose();
    note.dispose();
    super.dispose();
  }

  void leave() {
    if (widget.session != null) {
      widget.session!.onClosed();
      return;
    }
    setState(() => allowPop = true);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) Navigator.pop(context);
    });
  }

  Future<void> save() async {
    if (busy ||
        title.text.trim().isEmpty ||
        title.text.trim().runes.length > 500) {
      return;
    }
    FocusScope.of(context).focusedChild?.unfocus();
    setState(() => busy = true);
    final draft = TaskDraft(
      title: title.text,
      note: note.text,
      dueDay: due,
      reminder: reminder,
      recurrence: recurrence,
      myDay: day,
      listId: list,
      important: important,
    );
    final ok = await saveAction(
      context,
      () => ref.read(tasksProvider).editTask(widget.item.id, initial, draft),
    );
    if (!mounted) return;
    if (ok) {
      leave();
    } else {
      setState(() => busy = false);
    }
  }

  Future<void> remove() async {
    if (busy) return;
    if (dirty) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(context.words.saveBeforeDelete)));
      return;
    }
    final expected = baseline;
    final s = context.words,
        messenger = widget.session == null
            ? ScaffoldMessenger.of(context)
            : ScaffoldMessenger.of(Navigator.of(context).context),
        repo = ref.read(tasksProvider),
        id = widget.item.id;
    final confirm = await showDialog<bool>(
      context: context,
      builder: (c) => SvoiDoDesign.dialog(
        title: Text(s.remove),
        content: Text(title.text),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c, false),
            child: Text(s.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(c, true),
            child: Text(s.remove),
          ),
        ],
      ),
    );
    if (confirm != true || !mounted) return;
    setState(() => busy = true);
    final nav = Navigator.of(context);
    final subject = expected.draft.title;
    late UndoDelete undo;
    final ok = await saveAction(context, () async {
      undo = await repo.trashTasks({id}, expected: expected);
    });
    if (!ok) {
      if (mounted) setState(() => busy = false);
      return;
    }
    if (widget.session != null) {
      widget.session!.onClosed();
    } else if (nav.mounted && nav.canPop()) {
      nav.pop();
    }
    if (messenger.mounted) {
      showTaskUndo(
        messenger,
        s.deleted,
        s.undo,
        s.undoFailed,
        undo,
        subject: subject,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = context.words,
        lists = ref.watch(listsProvider).asData?.value ?? [];
    final today =
        ref.watch(todayProvider).asData?.value ?? calendarDay(DateTime.now());
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final calendar = MaterialLocalizations.of(context);
    final created = widget.item.created;
    final listName =
        lists.where((l) => l.id == list).firstOrNull?.name ?? s.inbox;
    final completed = widget.item.completed;
    final alarm = DateTime.tryParse(reminder ?? '');
    Future<void> chooseAlarm() async {
      final v = await pickReminder(context, reminder);
      if (v != null && mounted) setState(() => reminder = v.isEmpty ? null : v);
    }

    Future<void> changeTime() async {
      if (alarm == null) return chooseAlarm();
      final time = await showTimePicker(
        context: context,
        initialTime: TimeOfDay.fromDateTime(alarm),
      );
      if (!context.mounted || time == null) return;
      final v = await validateReminder(
        context,
        DateTime(alarm.year, alarm.month, alarm.day, time.hour, time.minute),
      );
      if (v != null && mounted) setState(() => reminder = v);
    }

    Widget group(Widget child) => Material(
      color: colors.surfaceContainer,
      borderRadius: SvoiDoDesign.controlRadius,
      clipBehavior: Clip.antiAlias,
      child: child,
    );
    // Controllers update the text locally. Only navigation and command
    // availability need a rebuild when text changes.
    (bool, bool, bool) controls() => (
      dirty,
      title.text.trim().isNotEmpty,
      title.text.trim().runes.length > 500,
    );
    final shown = controls();
    void textChanged(String _) {
      if (controls() != shown) setState(() {});
    }

    final landscape = SvoiDoDesign.shortLandscape(context);
    final VoidCallback? onSave = busy || !shown.$2 || shown.$3
        ? null
        : () => dirty ? save() : leave();
    return PopScope(
      canPop: widget.session != null || allowPop || (!dirty && !busy),
      onPopInvokedWithResult: (p, _) async {
        if (widget.session != null || p || busy) return;
        if (await confirmDiscard(context) && mounted) leave();
      },
      child: GlassScaffold(
        shadeFooter: true,
        appBar: SvoiDoDesign.pageBar(
          context,
          s.editTask,
          leading: widget.session == null
              ? null
              : BackButton(onPressed: widget.session!.requestClose),
          actions: [
            if (landscape)
              IconButton.filled(
                style: IconButton.styleFrom(foregroundColor: colors.onPrimary)
                    .copyWith(overlayColor: SvoiDoDesign.touchOverlay),
                tooltip: s.save,
                icon: const Icon(Icons.check_rounded),
                onPressed: onSave,
              ),
            PopupMenuButton<String>(
              popUpAnimationStyle: SvoiDoDesign.menuMotion(context),
              enabled: !busy,
              tooltip: s.more,
              onSelected: (action) {
                if (action == 'estimate') {
                  estimateTime(context, ref.read(databaseProvider), {
                    widget.item.id,
                  }, edit: true);
                } else if (action == 'focus') {
                  context.push('/focus/${Uri.encodeComponent(widget.item.id)}');
                } else {
                  remove();
                }
              },
              itemBuilder: (_) => [
                RoundedMenuItem(
                  value: 'estimate',
                  child: ListTile(
                    dense: true,
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(Icons.schedule),
                    title: Text(s.taskDuration),
                  ),
                ),
                if (!dirty && !completed)
                  RoundedMenuItem(
                    value: 'focus',
                    child: ListTile(
                      dense: true,
                      contentPadding: EdgeInsets.zero,
                      leading: const Icon(Icons.timer_outlined),
                      title: Text(s.oneTask),
                    ),
                  ),
                RoundedMenuItem(
                  value: 'remove',
                  child: ListTile(
                    dense: true,
                    contentPadding: EdgeInsets.zero,
                    leading: Icon(Icons.delete_outline, color: colors.error),
                    title: Text(s.remove),
                  ),
                ),
              ],
            ),
          ],
        ),
        bottomNavigationBar: landscape
            ? null
            : SafeArea(
                top: false,
                child: KeyboardInset(
                  child: Padding(
                    padding: SvoiDoDesign.footerPadding,
                    child: Tooltip(
                      message: s.save,
                      child: FilledButton.icon(
                        onPressed: onSave,
                        icon: const Icon(Icons.check_rounded),
                        label: Text(s.save),
                      ),
                    ),
                  ),
                ),
              ),
        body: GlassList(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
          children: [
            group(
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    IconButton(
                      tooltip: completed ? s.reopen : s.finish,
                      onPressed: busy || dirty
                          ? null
                          : () => toggleCompletion(
                              context,
                              ref.read(tasksProvider),
                              widget.item,
                            ),
                      icon: Icon(
                        completed
                            ? Icons.check_box_rounded
                            : Icons.check_box_outline_blank_rounded,
                        color: completed
                            ? colors.primary
                            : colors.onSurfaceVariant,
                      ),
                    ),
                    Expanded(
                      child: TextField(
                        enabled: !busy,
                        controller: title,
                        maxLength: 500,
                        minLines: 1,
                        maxLines: null,
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w600,
                          decoration: completed
                              ? TextDecoration.lineThrough
                              : null,
                        ),
                        decoration: InputDecoration(
                          hintText: s.taskTitle,
                          errorMaxLines: 4,
                          errorText: shown.$3 ? s.longName : null,
                          counterText: '',
                          border: InputBorder.none,
                          enabledBorder: InputBorder.none,
                          focusedBorder: InputBorder.none,
                          filled: false,
                          contentPadding: const EdgeInsets.symmetric(
                            vertical: 10,
                          ),
                        ),
                        onChanged: textChanged,
                      ),
                    ),
                    IconButton(
                      tooltip: important ? s.unmarkImportant : s.markImportant,
                      onPressed: busy
                          ? null
                          : () => setState(() => important = !important),
                      icon: Icon(
                        important
                            ? Icons.star_rounded
                            : Icons.star_border_rounded,
                        color: important
                            ? importanceColor(theme)
                            : colors.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            group(
              Column(
                children: [
                  _DetailLine(
                    icon: Icons.event_outlined,
                    label: s.due,
                    value: due == null
                        ? s.noDate
                        : due == today
                        ? s.today
                        : dateLabel(context, due!),
                    action: busy
                        ? null
                        : () async {
                            final v = await pickDueDay(context, due);
                            if (v != null && mounted) {
                              setState(() => due = v.isEmpty ? null : v);
                            }
                          },
                    trailing: due == null
                        ? null
                        : IconButton(
                            tooltip: s.noDate,
                            onPressed: busy
                                ? null
                                : () => setState(() => due = null),
                            icon: const Icon(Icons.close, size: 18),
                          ),
                  ),
                  _DetailLine(
                    icon: Icons.schedule_rounded,
                    label: s.reminderTime,
                    value: alarm == null
                        ? s.noReminder
                        : TimeOfDay.fromDateTime(alarm).format(context),
                    action: busy || completed ? null : changeTime,
                  ),
                  _DetailLine(
                    icon: Icons.notifications_none,
                    label: s.reminder,
                    value: alarm == null
                        ? null
                        : calendar.formatCompactDate(alarm),
                    action: busy || completed ? null : chooseAlarm,
                    trailing: Switch(
                      value: alarm != null,
                      onChanged: busy || completed
                          ? null
                          : (enabled) {
                              if (enabled) {
                                chooseAlarm();
                              } else {
                                setState(() => reminder = null);
                              }
                            },
                    ),
                  ),
                  _DetailLine(
                    icon: Icons.repeat,
                    label: s.repeatTask,
                    value: recurrence == null
                        ? s.noRepeat
                        : repeatLabel(context, recurrence),
                    action: busy || completed
                        ? null
                        : () async {
                            final v = await pickRepeat(context, recurrence);
                            if (v != null && mounted) {
                              setState(() {
                                recurrence = v.isEmpty ? null : v;
                              });
                            }
                          },
                  ),
                  _DetailLine(
                    icon: Icons.wb_sunny_outlined,
                    label: s.day,
                    action: busy
                        ? null
                        : () =>
                              setState(() => day = day == today ? null : today),
                    trailing: Switch(
                      value: day == today,
                      onChanged: busy
                          ? null
                          : (v) => setState(() => day = v ? today : null),
                    ),
                  ),
                  _DetailLine(
                    icon: Icons.list_rounded,
                    label: s.list,
                    value: listName,
                    action: busy
                        ? null
                        : () async {
                            final v = await pickList(context, lists);
                            if (v != null && mounted) {
                              setState(() => list = v.isEmpty ? null : v);
                            }
                          },
                  ),
                  if (!widget.item.completed) TaskTimerTile(widget.item.id),
                  StepsPanel(taskId: widget.item.id),
                ],
              ),
            ),
            const SizedBox(height: 16),
            group(
              Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  children: [
                    Row(
                      children: [
                        Icon(
                          Icons.description_outlined,
                          color: colors.onSurfaceVariant,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            s.note,
                            style: theme.textTheme.titleMedium,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      key: const ValueKey('task-note'),
                      controller: note,
                      enabled: !busy,
                      decoration: InputDecoration(
                        hintText: s.note,
                        fillColor: colors.surface,
                        enabledBorder: const OutlineInputBorder(
                          borderRadius: SvoiDoDesign.controlRadius,
                          borderSide: BorderSide.none,
                        ),
                      ),
                      minLines: 3,
                      maxLines: null,
                      onChanged: textChanged,
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            AttachmentsPanel(widget.item.id),
            Padding(
              padding: const EdgeInsets.only(top: 28, bottom: 8),
              child: Text(
                '${s.createdOn} · ${calendar.formatMediumDate(created)}, ${calendar.formatTimeOfDay(TimeOfDay.fromDateTime(created), alwaysUse24HourFormat: MediaQuery.alwaysUse24HourFormatOf(context))}',
                textAlign: TextAlign.center,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: colors.onSurfaceVariant,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DetailLine extends StatelessWidget {
  const _DetailLine({
    required this.icon,
    required this.label,
    required this.action,
    this.trailing,
    this.value,
  });
  final IconData icon;
  final String label;
  final String? value;
  final VoidCallback? action;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) => Column(
    children: [
      ListTile(
        leading: Icon(icon, size: 22),
        title: Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 8,
          children: [
            Text(label, style: Theme.of(context).textTheme.titleSmall),
            if (value != null)
              Text(
                value!,
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ),
          ],
        ),
        minTileHeight: 48,
        minLeadingWidth: 24,
        horizontalTitleGap: MediaQuery.textScalerOf(context).scale(14) > 20
            ? 4
            : 12,
        contentPadding: const EdgeInsets.only(left: 12, right: 4),
        trailing: trailing ?? const Icon(Icons.chevron_right, size: 20),
        onTap: action,
      ),
      const Divider(height: 1, indent: 12, endIndent: 12),
    ],
  );
}
