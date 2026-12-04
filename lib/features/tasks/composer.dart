import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:svoido/app/common.dart';
import 'package:svoido/app/design.dart';
import 'package:svoido/app/providers.dart';
import 'package:svoido/features/tasks/task.dart';
import 'package:uuid/uuid.dart';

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
            padding: const EdgeInsets.fromLTRB(12, 10, 12, 8),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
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
                          labelText: s.taskTitle,
                          counterText: '',
                        ),
                        textInputAction: TextInputAction.done,
                        onChanged: (_) => setState(() {}),
                        onSubmitted: (_) => submit(),
                      ),
                    ),
                    IconButton.filled(
                      tooltip: s.saveTask,
                      onPressed: busy || title.text.trim().isEmpty
                          ? null
                          : submit,
                      icon: const Icon(Icons.arrow_upward),
                    ),
                    IconButton(
                      tooltip: s.close,
                      onPressed: busy ? null : close,
                      icon: const Icon(Icons.close),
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
                const SizedBox(height: 6),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    spacing: 6,
                    children: [
                      ActionChip(
                        avatar: const Icon(Icons.list_alt),
                        label: Text(name),
                        onPressed: busy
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
                      ActionChip(
                        avatar: const Icon(Icons.event_outlined),
                        label: Text(
                          due == null ? s.due : dateLabel(context, due!),
                        ),
                        onPressed: busy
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
                      FilterChip(
                        label: Text(s.important),
                        selected: important,
                        onSelected: busy
                            ? null
                            : (v) => setState(() {
                                important = v;
                                changes = true;
                              }),
                      ),
                      FilterChip(
                        label: Text(s.day),
                        selected: day,
                        onSelected: busy
                            ? null
                            : (v) => setState(() {
                                day = v;
                                changes = true;
                              }),
                      ),
                      FilterChip(
                        label: Text(s.note),
                        selected: noteOpen,
                        onSelected: busy
                            ? null
                            : (v) => setState(() => noteOpen = v),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
