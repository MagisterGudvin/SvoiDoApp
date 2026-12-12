import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:svoido/app/backdrop.dart';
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
  bool showCompleted = false;

  String sentenceCase(String text) => text[0].toUpperCase() + text.substring(1);

  void openComposer() {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      isDismissible: false,
      enableDrag: false,
      showDragHandle: false,
      builder: (_) =>
          QuickTaskComposer(scope: widget.scope, listId: widget.listId),
    );
  }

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
      limit: limit + 1,
    );
    final lists = ref.watch(listsProvider).asData?.value ?? const [];
    final names = {for (final list in lists) list.id: list.name};
    final name = scope == TaskScope.list
        ? names[widget.listId] ?? s.list
        : scopeName(s, scope);
    final canCreate = !{
      TaskScope.done,
      TaskScope.trash,
      TaskScope.search,
    }.contains(scope);
    final deletedLists = scope == TaskScope.trash
        ? ref.watch(deletedListsProvider)
        : null;
    final rows = ref.watch(tasksInViewProvider(q));
    final theme = Theme.of(context);
    return DayBackdrop(
      listId: widget.listId,
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          surfaceTintColor: Colors.transparent,
          scrolledUnderElevation: 0,
          actions: [
            PopupMenuButton<String>(
              tooltip: s.more,
              onSelected: (path) => context.push(path),
              itemBuilder: (_) => [
                PopupMenuItem(
                  value: widget.listId == null
                      ? '/appearance'
                      : '/list/${widget.listId}/appearance',
                  child: ListTile(
                    dense: true,
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(Icons.palette_outlined),
                    title: Text(s.appearance),
                  ),
                ),
              ],
            ),
          ],
        ),
        floatingActionButton: canCreate
            ? FloatingActionButton(
                tooltip: s.addTask,
                shape: const CircleBorder(),
                foregroundColor: theme.colorScheme.onPrimary,
                backgroundColor: theme.colorScheme.primary,
                onPressed: openComposer,
                child: const Icon(Icons.add_rounded, size: 31),
              )
            : null,
        body: SafeArea(
          top: false,
          child: CustomScrollView(
            slivers: [
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(20, 2, 20, 20),
                sliver: SliverList.list(
                  children: [
                    Semantics(
                      header: true,
                      child: Text(
                        name,
                        style: theme.textTheme.headlineLarge?.copyWith(
                          fontWeight: FontWeight.w700,
                          letterSpacing: -.8,
                          color: Color.lerp(
                            theme.colorScheme.onSurface,
                            theme.colorScheme.primary,
                            .4,
                          ),
                        ),
                      ),
                    ),
                    if (scope == TaskScope.day)
                      Text(
                        sentenceCase(s.dayHeadingDate(DateTime.parse(today))),
                        style: theme.textTheme.bodyLarge?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    if (scope == TaskScope.search)
                      Padding(
                        padding: const EdgeInsets.only(top: 12),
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
                  ],
                ),
              ),
              if (deletedLists != null)
                SliverToBoxAdapter(
                  child: LoadView(
                    value: deletedLists,
                    onRetry: () => ref.invalidate(deletedListsProvider),
                    data: (items) => Column(
                      children: [
                        for (final item in items)
                          ListTile(
                            leading: const Icon(Icons.list_alt),
                            title: Text(item.name),
                            trailing: IconButton(
                              tooltip: s.restoreList,
                              icon: const Icon(Icons.restore),
                              onPressed: () => saveAction(
                                context,
                                () => ref
                                    .read(tasksProvider)
                                    .setListDeleted(item.id, false),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ...rows.when(
                loading: () => [
                  const SliverFillRemaining(
                    hasScrollBody: false,
                    child: Center(child: CircularProgressIndicator()),
                  ),
                ],
                error: (_, _) => [
                  SliverFillRemaining(
                    hasScrollBody: false,
                    child: Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(s.storageError),
                          TextButton(
                            onPressed: () =>
                                ref.invalidate(tasksInViewProvider(q)),
                            child: Text(s.retry),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
                data: (items) {
                  if (items.isEmpty &&
                      deletedLists != null &&
                      (deletedLists.asData?.value.isNotEmpty ?? true)) {
                    return [];
                  }
                  if (items.isEmpty) {
                    final searching = scope == TaskScope.search;
                    return [
                      SliverFillRemaining(
                        hasScrollBody: false,
                        child: Center(
                          child: Padding(
                            padding: const EdgeInsets.fromLTRB(24, 0, 24, 80),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  searching
                                      ? Icons.search_rounded
                                      : scope == TaskScope.day
                                      ? Icons.wb_sunny_outlined
                                      : Icons.check_circle_outline_rounded,
                                  size: 36,
                                  color: theme.colorScheme.primary,
                                ),
                                const SizedBox(height: 12),
                                Text(
                                  searching
                                      ? (phrase.trim().isEmpty
                                            ? s.searchHint
                                            : s.noResults)
                                      : s.noTasks,
                                  textAlign: TextAlign.center,
                                  style: theme.textTheme.bodyLarge,
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ];
                  }
                  final paged = items.take(limit).toList(growable: false);
                  final hasMore = items.length > limit;
                  final separateCompleted =
                      scope != TaskScope.done &&
                      scope != TaskScope.trash &&
                      scope != TaskScope.search;
                  final active = separateCompleted
                      ? paged.where((t) => !t.completed).toList()
                      : paged;
                  final done = separateCompleted
                      ? paged.where((t) => t.completed).toList()
                      : <TaskItem>[];
                  return [
                    if (active.isNotEmpty) group(active, names, today),
                    if (done.isNotEmpty)
                      SliverPadding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 6,
                        ),
                        sliver: SliverToBoxAdapter(
                          child: ListTile(
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 8,
                            ),
                            onTap: () =>
                                setState(() => showCompleted = !showCompleted),
                            title: Text(
                              '${s.done} (${done.length}${hasMore ? '+' : ''})',
                            ),
                            trailing: Icon(
                              showCompleted
                                  ? Icons.expand_less
                                  : Icons.expand_more,
                            ),
                          ),
                        ),
                      ),
                    if (showCompleted && done.isNotEmpty)
                      group(done, names, today),
                    if (hasMore && (done.isEmpty || showCompleted))
                      SliverToBoxAdapter(
                        child: TextButton(
                          onPressed: () => setState(() => limit += 80),
                          child: Text(s.more),
                        ),
                      ),
                    const SliverToBoxAdapter(child: SizedBox(height: 90)),
                  ];
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<bool> swipe(TaskItem item, DismissDirection direction) async {
    final s = context.words;
    final repo = ref.read(tasksProvider);
    final delete = direction == DismissDirection.endToStart;
    Future<void> change(bool undo) => delete
        ? repo.setDeleted(item.id, !undo)
        : repo.setCompleted(item.id, undo ? item.completed : !item.completed);
    final ok = await saveAction(context, () => change(false));
    if (ok && mounted) {
      final message = delete
          ? s.deleted
          : item.completed
          ? s.taskReopened
          : s.taskCompleted;
      showTaskUndo(
        ScaffoldMessenger.of(context),
        message,
        s.undo,
        s.saveError,
        () => change(true),
      );
    }
    // SQLite drives row removal and regrouping, including in search results.
    return false;
  }

  Widget group(List<TaskItem> items, Map<String, String> names, String today) {
    const radius = Radius.circular(15);
    return SliverPadding(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      sliver: SliverList.builder(
        itemCount: items.length,
        itemBuilder: (context, index) {
          final item = items[index];
          final first = index == 0, last = index == items.length - 1;
          final row = _TaskRow(
            item: item,
            today: today,
            listName:
                widget.scope == TaskScope.list ||
                    widget.scope == TaskScope.inbox
                ? null
                : names[item.draft.listId] ?? context.words.inbox,
          );
          return TaskCardSurface(
            key: ValueKey(item.id),
            listId: widget.listId,
            borderRadius: BorderRadius.vertical(
              top: first ? radius : Radius.zero,
              bottom: last ? radius : Radius.zero,
            ),
            child: item.deleted
                ? row
                : Dismissible(
                    key: ValueKey(item.id),
                    background: _SwipeHint(
                      icon: item.completed ? Icons.undo : Icons.check,
                      label: item.completed
                          ? context.words.reopen
                          : context.words.finish,
                      delete: false,
                    ),
                    secondaryBackground: _SwipeHint(
                      icon: Icons.delete_outline,
                      label: context.words.remove,
                      delete: true,
                    ),
                    confirmDismiss: (direction) => swipe(item, direction),
                    child: row,
                  ),
          );
        },
      ),
    );
  }
}

class _TaskRow extends ConsumerWidget {
  const _TaskRow({
    required this.item,
    required this.today,
    required this.listName,
  });
  final TaskItem item;
  final String today;
  final String? listName;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = context.words, repo = ref.read(tasksProvider), draft = item.draft;
    final theme = Theme.of(context);
    final ink = theme.colorScheme.onSurfaceVariant;
    final subStyle = theme.textTheme.bodySmall?.copyWith(color: ink);
    Widget metadata(IconData icon, String label) => Text.rich(
      TextSpan(
        children: [
          WidgetSpan(
            alignment: PlaceholderAlignment.middle,
            child: Icon(icon, size: 14, color: ink),
          ),
          TextSpan(text: ' $label'),
        ],
      ),
      style: subStyle,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
    );
    return InkWell(
      onTap: item.deleted ? null : () => context.push('/task/${item.id}'),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 3, vertical: 3),
        child: Row(
          children: [
            if (item.deleted)
              SizedBox(width: 48, child: Icon(Icons.delete_outline, color: ink))
            else
              IconButton(
                tooltip: item.completed ? s.reopen : s.finish,
                icon: Icon(
                  item.completed
                      ? Icons.check_circle_rounded
                      : Icons.radio_button_unchecked,
                  color: item.completed ? theme.colorScheme.primary : ink,
                ),
                onPressed: () => saveAction(
                  context,
                  () => repo.setCompleted(item.id, !item.completed),
                ),
              ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 7),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      draft.title,
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.titleSmall?.copyWith(
                        color: item.completed
                            ? ink
                            : theme.colorScheme.onSurface,
                        decoration: item.completed
                            ? TextDecoration.lineThrough
                            : null,
                      ),
                    ),
                    if (draft.dueDay != null || listName != null)
                      Padding(
                        padding: const EdgeInsets.only(top: 3),
                        child: Wrap(
                          spacing: 8,
                          runSpacing: 2,
                          children: [
                            if (draft.dueDay case final date?)
                              metadata(
                                Icons.event_outlined,
                                date == today
                                    ? s.today
                                    : dateLabel(context, date),
                              ),
                            if (listName case final name?)
                              metadata(Icons.list_alt_rounded, name),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
            ),
            if (item.deleted)
              IconButton(
                tooltip: s.restore,
                icon: const Icon(Icons.restore),
                onPressed: () =>
                    saveAction(context, () => repo.setDeleted(item.id, false)),
              )
            else
              IconButton(
                tooltip: draft.important ? s.unmarkImportant : s.markImportant,
                icon: Icon(
                  draft.important
                      ? Icons.star_rounded
                      : Icons.star_border_rounded,
                  color: draft.important ? importanceColor(theme) : ink,
                ),
                onPressed: () => saveAction(
                  context,
                  () => repo.setImportant(item.id, !draft.important),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _SwipeHint extends StatelessWidget {
  const _SwipeHint({
    required this.icon,
    required this.label,
    required this.delete,
  });
  final IconData icon;
  final String label;
  final bool delete;
  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final ink = delete ? scheme.onErrorContainer : scheme.onPrimaryContainer;
    return ColoredBox(
      color: delete ? scheme.errorContainer : scheme.primaryContainer,
      child: Align(
        alignment: delete
            ? AlignmentDirectional.centerEnd
            : AlignmentDirectional.centerStart,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, color: ink),
              const SizedBox(width: 8),
              Flexible(
                child: Text(label, style: TextStyle(color: ink)),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
