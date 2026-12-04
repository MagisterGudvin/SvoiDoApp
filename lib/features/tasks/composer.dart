import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:svoido/app/common.dart';
import 'package:svoido/app/design.dart';
import 'package:svoido/app/providers.dart';
import 'package:svoido/features/tasks/task.dart';
import 'package:uuid/uuid.dart';

Color importanceColor(ThemeData theme) => theme.brightness == Brightness.dark
    ? const Color(0xfff39bd7)
    : const Color(0xff9d286b);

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
  final initial = DateTime.tryParse(current ?? '') ?? now;
  final value = await showDatePicker(
    context: context,
    initialDate: initial,
    firstDate: DateTime(1900),
    lastDate: DateTime(2200, 12, 31),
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

class QuickTaskComposer extends ConsumerStatefulWidget {
  const QuickTaskComposer({required this.scope, this.listId, super.key});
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
  String? due;
  String id = const Uuid().v4();
  bool busy = false, allowPop = false, noteOpen = false, changes = false;
  bool get dirty =>
      title.text.trim().isNotEmpty || note.text.isNotEmpty || changes;
  @override
  void dispose() {
    title.dispose();
    note.dispose();
    focus.dispose();
    super.dispose();
  }

  Future<void> close() async {
    if (busy) return;
    if (dirty && !await confirmDiscard(context)) return;
    if (!mounted) return;
    setState(() => allowPop = true);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) Navigator.pop(context);
    });
  }

  Future<void> submit() async {
    if (busy || title.text.trim().isEmpty) return;
    setState(() => busy = true);
    if (widget.scope == TaskScope.planned && due == null) {
      final choice = await pickDueDay(context, null);
      if (!mounted) return;
      if (choice == null || choice.isEmpty) {
        setState(() => busy = false);
        return;
      }
      due = choice;
    }
    final draft = TaskDraft(
      title: title.text,
      note: note.text,
      listId: listId,
      important: important,
      dueDay: due,
      myDay: day ? calendarDay(DateTime.now()) : null,
    );
    final ok = await saveAction(
      context,
      () => ref.read(tasksProvider).createTask(id, draft),
    );
    if (!mounted) return;
    setState(() {
      busy = false;
      if (ok) {
        title.clear();
        note.clear();
        id = const Uuid().v4();
        due = null;
        listId = widget.listId;
        important = widget.scope == TaskScope.important;
        day = widget.scope == TaskScope.day;
        noteOpen = false;
        changes = false;
      }
    });
    if (ok) focus.requestFocus();
  }

  @override
  Widget build(BuildContext context) {
    final s = context.words,
        lists = ref.watch(listsProvider).asData?.value ?? [];
    final name =
        lists.where((l) => l.id == listId).firstOrNull?.name ?? s.inbox;
    final theme = Theme.of(context);
    return PopScope(
      canPop: allowPop || (!dirty && !busy),
      onPopInvokedWithResult: (p, _) {
        if (!p) close();
      },
      child: Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: SafeArea(
          top: false,
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(12, 9, 12, 4),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 36,
                  height: 3,
                  margin: const EdgeInsets.only(bottom: 10),
                  decoration: BoxDecoration(
                    color: theme.colorScheme.outlineVariant,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: title,
                        focusNode: focus,
                        autofocus: true,
                        maxLength: 500,
                        enabled: !busy,
                        decoration: InputDecoration(
                          hintText: s.taskTitle,
                          counterText: '',
                          isDense: true,
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 12,
                          ),
                        ),
                        textInputAction: TextInputAction.done,
                        onChanged: (_) => setState(() {}),
                        onSubmitted: (_) => submit(),
                      ),
                    ),
                    const SizedBox(width: 6),
                    IconButton.filled(
                      tooltip: s.saveTask,
                      onPressed: busy || title.text.trim().isEmpty
                          ? null
                          : submit,
                      icon: const Icon(Icons.check_rounded),
                    ),
                  ],
                ),
                if (noteOpen)
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: TextField(
                      controller: note,
                      enabled: !busy,
                      maxLines: 2,
                      decoration: InputDecoration(labelText: s.note),
                      onChanged: (_) => setState(() {}),
                    ),
                  ),
                const SizedBox(height: 8),
                Divider(height: 1, color: theme.colorScheme.outlineVariant),
                LayoutBuilder(
                  builder: (context, constraints) {
                    final width = (constraints.maxWidth / 6).clamp(48.0, 100.0);
                    return SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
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
                                      setState(() {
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
                                      setState(() {
                                        due = v.isEmpty ? null : v;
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
                                : () => setState(() {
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
                                : () => setState(() {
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
                            label: s.close,
                            action: busy ? null : close,
                          ),
                        ],
                      ),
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
    this.selected = false,
  });
  final double width;
  final IconData icon;
  final String label;
  final VoidCallback? action;
  final String? tooltip;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color = selected
        ? theme.colorScheme.primary
        : theme.colorScheme.onSurfaceVariant;
    return SizedBox(
      width: width,
      child: Tooltip(
        message: tooltip ?? label,
        child: Semantics(
          button: true,
          selected: selected,
          child: InkWell(
            onTap: action,
            borderRadius: BorderRadius.circular(10),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 9),
              child: Column(
                children: [
                  Icon(icon, size: 22, color: color),
                  const SizedBox(height: 4),
                  Text(
                    label,
                    maxLines: 2,
                    textAlign: TextAlign.center,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.labelSmall?.copyWith(color: color),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
