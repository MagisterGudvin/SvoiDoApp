import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:svoido/app/common.dart';
import 'package:svoido/app/design.dart';
import 'package:svoido/app/providers.dart';
import 'package:svoido/features/tasks/composer.dart';
import 'package:svoido/features/tasks/task.dart';

class TaskDetailsScreen extends ConsumerWidget {
  const TaskDetailsScreen(this.id, {super.key});
  final String id;
  @override
  Widget build(BuildContext context, WidgetRef ref) => LoadView(
    value: ref.watch(taskProvider(id)),
    onRetry: () => ref.invalidate(taskProvider(id)),
    data: (item) {
      if (item == null || item.deleted) {
        return Scaffold(
          appBar: AppBar(),
          body: Center(child: Text(context.words.notFound)),
        );
      }
      return _TaskEditor(item, key: ValueKey(item.id));
    },
  );
}

class _TaskEditor extends ConsumerStatefulWidget {
  const _TaskEditor(this.item, {super.key});
  final TaskItem item;
  @override
  ConsumerState<_TaskEditor> createState() => _EditorState();
}

class _EditorState extends ConsumerState<_TaskEditor> {
  late final initial = widget.item.draft;
  late final title = TextEditingController(text: initial.title),
      note = TextEditingController(text: initial.note);
  late String? due = initial.dueDay, day = initial.myDay, list = initial.listId;
  late bool important = initial.important;
  bool busy = false, allowPop = false;
  bool get dirty =>
      title.text != initial.title ||
      note.text != initial.note ||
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
    setState(() => allowPop = true);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) Navigator.pop(context);
    });
  }

  Future<void> save() async {
    if (busy || title.text.trim().isEmpty) return;
    setState(() => busy = true);
    final draft = TaskDraft(
      title: title.text,
      note: note.text,
      dueDay: due,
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
    final s = context.words,
        messenger = ScaffoldMessenger.of(context),
        repo = ref.read(tasksProvider),
        id = widget.item.id;
    final confirm = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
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
    final ok = await saveAction(context, () => repo.setDeleted(id, true));
    if (!ok) {
      if (mounted) setState(() => busy = false);
      return;
    }
    if (nav.mounted && nav.canPop()) nav.pop();
    if (messenger.mounted) {
      messenger.showSnackBar(
        SnackBar(
          content: Text(s.deleted),
          action: SnackBarAction(
            label: s.undo,
            onPressed: () async {
              try {
                await repo.setDeleted(id, false);
              } catch (_) {
                if (messenger.mounted) {
                  messenger.showSnackBar(SnackBar(content: Text(s.saveError)));
                }
              }
            },
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = context.words,
        lists = ref.watch(listsProvider).asData?.value ?? [];
    final today =
        ref.watch(todayProvider).asData?.value ?? calendarDay(DateTime.now());
    return PopScope(
      canPop: allowPop || (!dirty && !busy),
      onPopInvokedWithResult: (p, _) async {
        if (p || busy) return;
        if (await confirmDiscard(context) && mounted) leave();
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text(s.details),
          actions: [
            IconButton(
              tooltip: s.remove,
              onPressed: busy ? null : remove,
              icon: const Icon(Icons.delete_outline),
            ),
          ],
        ),
        body: SafeArea(
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              TextField(
                controller: title,
                maxLength: 500,
                decoration: InputDecoration(labelText: s.taskTitle),
                onChanged: (_) => setState(() {}),
              ),
              CheckboxListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(s.done),
                value: widget.item.completed,
                onChanged: busy
                    ? null
                    : (v) => saveAction(
                        context,
                        () => ref
                            .read(tasksProvider)
                            .setCompleted(widget.item.id, v!),
                      ),
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(s.important),
                value: important,
                onChanged: busy ? null : (v) => setState(() => important = v),
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(s.day),
                value: day == today,
                onChanged: busy
                    ? null
                    : (v) => setState(() => day = v ? today : null),
              ),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.event_outlined),
                title: Text(s.due),
                subtitle: Text(
                  due == null ? s.noDate : dateLabel(context, due!),
                ),
                onTap: busy
                    ? null
                    : () async {
                        final v = await pickDueDay(context, due);
                        if (v != null && mounted) {
                          setState(() => due = v.isEmpty ? null : v);
                        }
                      },
              ),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.list_alt),
                title: Text(s.list),
                subtitle: Text(
                  lists.where((l) => l.id == list).firstOrNull?.name ?? s.inbox,
                ),
                onTap: busy
                    ? null
                    : () async {
                        final v = await pickList(context, lists);
                        if (v != null && mounted) {
                          setState(() => list = v.isEmpty ? null : v);
                        }
                      },
              ),
              TextField(
                controller: note,
                decoration: InputDecoration(labelText: s.note),
                minLines: 2,
                maxLines: 6,
                onChanged: (_) => setState(() {}),
              ),
              const SizedBox(height: 12),
              Text(
                '${s.createdOn} · ${MaterialLocalizations.of(context).formatCompactDate(widget.item.created)}',
              ),
              const SizedBox(height: 16),
              FilledButton(
                onPressed: busy || title.text.trim().isEmpty ? null : save,
                child: Text(s.save),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
