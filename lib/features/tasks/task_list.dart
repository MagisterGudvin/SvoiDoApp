import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:svoido/app/common.dart';
import 'package:svoido/app/design.dart';
import 'package:svoido/app/providers.dart';
import 'package:svoido/features/tasks/composer.dart';
import 'package:svoido/features/tasks/task.dart';

class TaskListScreen extends ConsumerStatefulWidget {
  const TaskListScreen({required this.scope, this.listId, super.key});
  final TaskScope scope;
  final String? listId;
  @override
  ConsumerState<TaskListScreen> createState() => _ViewState();
}

class _ViewState extends ConsumerState<TaskListScreen> {
  String phrase = '';
  int limit = 80;
  @override
  Widget build(BuildContext context) {
    final s = context.words, scope = widget.scope;
    final today =
        ref.watch(todayProvider).asData?.value ?? calendarDay(DateTime.now());
    final q = (
      scope: scope,
      listId: widget.listId,
      today: today,
      phrase: phrase,
      limit: limit,
    );
    final lists = ref.watch(listsProvider);
    final name = scope == TaskScope.list
        ? lists.asData?.value
                  .where((l) => l.id == widget.listId)
                  .firstOrNull
                  ?.name ??
              s.list
        : scopeName(s, scope);
    final canCreate = ![
      TaskScope.done,
      TaskScope.trash,
      TaskScope.search,
    ].contains(scope);
    final rows = ref.watch(tasksInViewProvider(q));
    return Scaffold(
      appBar: AppBar(title: Text(name)),
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (scope == TaskScope.day)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                child: Text(
                  MaterialLocalizations.of(context)
                      .formatFullDate(DateTime.parse(today)),
                  style: Theme.of(context).textTheme.titleSmall,
                ),
              ),
            if (scope == TaskScope.search)
              Padding(
                padding: const EdgeInsets.all(12),
                child: TextField(
                  autofocus: true,
                  decoration: InputDecoration(
                    prefixIcon: const Icon(Icons.search),
                    labelText: s.searchHint,
                  ),
                  onChanged: (v) => setState(() {
                    phrase = v;
                    limit = 80;
                  }),
                ),
              ),
            Expanded(
              child: LoadView(
                value: rows,
                onRetry: () => ref.invalidate(tasksInViewProvider(q)),
                data: (items) {
                  if (items.isEmpty) {
                    return Center(
                      child: Text(
                        scope == TaskScope.search
                            ? (phrase.trim().isEmpty
                                  ? s.searchHint
                                  : s.noResults)
                            : s.noTasks,
                      ),
                    );
                  }
                  final startCompleted = items.indexWhere((t) => t.completed);
                  return ListView.builder(
                    itemCount: items.length + (items.length == limit ? 1 : 0),
                    itemBuilder: (context, index) {
                      if (index == items.length) {
                        return TextButton(
                          onPressed: () => setState(() => limit += 80),
                          child: Text(s.more),
                        );
                      }
                      final item = items[index];
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (index == startCompleted &&
                              scope != TaskScope.done &&
                              scope != TaskScope.trash)
                            Padding(
                              padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
                              child: Text(s.done),
                            ),
                          _TaskRow(key: ValueKey(item.id), item: item),
                        ],
                      );
                    },
                  );
                },
              ),
            ),
            if (canCreate)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 6, 16, 12),
                child: FilledButton.tonalIcon(
                  icon: const Icon(Icons.add),
                  label: Text(s.addTask),
                  onPressed: () => showModalBottomSheet<void>(
                    context: context,
                    isScrollControlled: true,
                    useSafeArea: true,
                    isDismissible: false,
                    enableDrag: false,
                    builder: (_) =>
                        QuickTaskComposer(scope: scope, listId: widget.listId),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _TaskRow extends ConsumerWidget {
  const _TaskRow({required this.item, super.key});
  final TaskItem item;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = context.words, repo = ref.read(tasksProvider), draft = item.draft;
    return ListTile(
      leading: item.deleted
          ? const Icon(Icons.delete_outline)
          : IconButton(
              tooltip: item.completed ? s.reopen : s.finish,
              icon: Icon(
                item.completed
                    ? Icons.check_circle
                    : Icons.radio_button_unchecked,
              ),
              onPressed: () => saveAction(
                context,
                () => repo.setCompleted(item.id, !item.completed),
              ),
            ),
      title: Text(
        draft.title,
        style: item.completed
            ? const TextStyle(decoration: TextDecoration.lineThrough)
            : null,
      ),
      subtitle: draft.dueDay != null
          ? Text('${s.due} · ${dateLabel(context, draft.dueDay!)}')
          : null,
      trailing: item.deleted
          ? IconButton(
              tooltip: s.restore,
              icon: const Icon(Icons.restore),
              onPressed: () =>
                  saveAction(context, () => repo.setDeleted(item.id, false)),
            )
          : IconButton(
              tooltip: draft.important ? s.unmarkImportant : s.markImportant,
              icon: Icon(draft.important ? Icons.star : Icons.star_border),
              onPressed: () => saveAction(
                context,
                () => repo.setImportant(item.id, !draft.important),
              ),
            ),
      onTap: item.deleted ? null : () => context.push('/task/${item.id}'),
    );
  }
}
