import 'package:svoido/features/home/task_pane.dart';
import 'package:svoido/app/glass.dart';
import 'package:svoido/features/tasks/workload.dart';
import 'package:svoido/features/tasks/input_settings.dart';
import 'package:svoido/features/home/list_symbols.dart';
import 'package:svoido/app/reading.dart';

import 'package:svoido/features/tasks/schedule_picker.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:svoido/app/backdrop.dart';
import 'package:svoido/app/common.dart';
import 'package:svoido/app/design.dart';
import 'package:svoido/app/providers.dart';
import 'package:svoido/features/tasks/composer.dart';
import 'package:svoido/features/tasks/task.dart';
import 'package:svoido/features/tasks/completion.dart';

final _listsByIdProvider = Provider.autoDispose((ref) {
  final lists =
      ref.watch(listsProvider).asData?.value ?? const <PersonalList>[];
  return {for (final list in lists) list.id: list};
});

class TaskListScreen extends ConsumerStatefulWidget {
  const TaskListScreen({
    required this.scope,
    required this.cardOpacity,
    this.listId,
    this.compose = false,
    this.dashboard = false,
    this.memory,
    super.key,
  });
  final int cardOpacity;
  final TaskViewMemory? memory;
  final bool compose, dashboard;
  final TaskScope scope;
  final String? listId;

  @override
  ConsumerState<TaskListScreen> createState() => TaskViewState();
}

class TaskViewMemory {
  TaskViewMemory([this.onModeChanged]);
  final VoidCallback? onModeChanged;
  int limit = 80;
  bool showCompleted = false;
  TaskSort sort = TaskSort.newest;
}

class TaskViewState extends ConsumerState<TaskListScreen> {
  String phrase = '';
  static const pageSize = 80;
  late final memory = widget.memory ?? TaskViewMemory();
  int get limit => memory.limit;
  set limit(int value) => memory.limit = value;
  bool get showCompleted => memory.showCompleted;
  set showCompleted(bool value) => memory.showCompleted = value;
  TaskSort get sort => memory.sort;
  set sort(TaskSort value) => memory.sort = value;
  void selectTasks() => setState(() => selecting = true);
  void suggest() => setState(() => suggesting = true);
  bool _suggesting = false, _selecting = false, busy = false;
  bool get suggesting => _suggesting;
  bool get selecting => _selecting;
  set suggesting(bool value) {
    _suggesting = value;
    memory.onModeChanged?.call();
  }

  set selecting(bool value) {
    _selecting = value;
    memory.onModeChanged?.call();
  }

  final selected = <String>{};

  void leaveMode() {
    if (busy) return;
    setState(() {
      if (selecting) {
        selecting = false;
        selected.clear();
      } else {
        suggesting = false;
      }
    });
  }

  void toggle(String id) {
    if (busy) return;
    setState(() {
      selecting = true;
      if (!selected.add(id)) selected.remove(id);
    });
  }

  Future<void> apply(TaskAction action, String today, {String? single}) async {
    if (busy) return;
    final ids = single == null ? selected.toSet() : {single};
    if (ids.isEmpty) return;
    final editing = TaskPane.of(context)?.session;
    if (action == TaskAction.trash &&
        editing != null &&
        ids.contains(editing.id)) {
      if (!await editing.canLeave() || !mounted) return;
      editing.onClosed();
    }
    final repo = ref.read(tasksProvider), s = context.words;
    setState(() => busy = true);
    late UndoDelete undo;
    CompletionUndo? completion;
    Future<void> run() async {
      if (action == TaskAction.trash) {
        undo = await repo.trashTasks(ids);
      } else if (action == TaskAction.complete) {
        completion = await repo.completeWithUndo(ids);
      } else {
        await repo.applyTasks(ids, action, today: today);
      }
    }

    final ok = await saveAction(
      context,
      () => single != null
          ? run()
          : repo.withSelection(ids, (
              scope: widget.scope,
              listId: widget.listId,
              today: today,
              phrase: phrase.trim().toLowerCase(),
              limit: limit,
            ), run),
    );
    if (!mounted) return;
    setState(() => busy = false);
    if (!ok) {
      if (single == null) leaveMode();
      return;
    }
    if (single == null) leaveMode();
    final messenger = ScaffoldMessenger.of(context);
    if (action == TaskAction.trash) {
      showTaskUndo(
        messenger,
        s.bulkDeleted,
        s.undo,
        s.undoFailed,
        undo,
        subject: '× ${ids.length}',
      );
    } else if (completion case final result?) {
      showTaskUndo(
        messenger,
        s.tasksCompleted,
        s.undo,
        s.undoFailed,
        result.undo,
        subject: '× ${result.count}',
        icon: Icons.check_circle_outline,
      );
    } else if (!suggesting) {
      messenger.showSnackBar(
        SnackBar(
          content: Text(s.applied),
          duration: const Duration(seconds: 2),
        ),
      );
    }
  }

  Widget review(String today, List<TaskItem> items) {
    final s = context.words;
    final date = DateTime.parse(today);
    final period = ref.watch(reviewPeriodProvider);
    if (period == null || items.isEmpty) return const SizedBox.shrink();
    final evening = period == ReviewPeriod.evening;
    final key = '$today-${evening ? 'pm' : 'am'}';
    final last = ref.watch(dismissedReview);
    if (!last.hasValue || last.value == key) return const SizedBox.shrink();
    final open = items.where((t) => !t.completed).toList();
    if (!evening && open.isEmpty) return const SizedBox.shrink();
    final early = open
        .where(
          (t) =>
              t.draft.reminder?.startsWith('${today}T') == true &&
              t.draft.reminder!.compareTo('${today}T12:00') < 0,
        )
        .length;
    final tomorrow = calendarDay(DateTime(date.year, date.month, date.day + 1));
    Future<void> dismiss() async {
      final saved = await saveAction(context, () async {
        await inputChannel.invokeMethod<void>('dismiss', key);
      });
      if (saved && mounted) ref.invalidate(dismissedReview);
    }

    Future<void> moveToTomorrow() async {
      final chosen = open.map((t) => t.id).toSet();
      final ids = await showDialog<Set<String>>(
        context: context,
        builder: (dialog) {
          return StatefulBuilder(
            builder: (context, change) => AlertDialog(
              title: Text(s.moveTomorrow),
              content: SizedBox(
                width: 420,
                child: ListView(
                  shrinkWrap: true,
                  children: [
                    Text(s.reviewHint),
                    for (final t in open)
                      CheckboxListTile(
                        value: chosen.contains(t.id),
                        title: Text(t.draft.title),
                        onChanged: (v) => change(() {
                          if (v == true) {
                            chosen.add(t.id);
                          } else {
                            chosen.remove(t.id);
                          }
                        }),
                      ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(dialog),
                  child: Text(s.cancel),
                ),
                FilledButton(
                  onPressed: chosen.isEmpty
                      ? null
                      : () => Navigator.pop(dialog, chosen),
                  child: Text(s.moveTomorrow),
                ),
              ],
            ),
          );
        },
      );
      if (ids == null || !mounted) return;
      setState(() => busy = true);
      final ok = await saveAction(context, () async {
        if (calendarDay(ref.read(localClockProvider)()) != today) {
          throw TaskConflict();
        }
        final repo = ref.read(tasksProvider);
        await repo.withSelection(
          ids,
          (
            scope: TaskScope.day,
            listId: null,
            today: today,
            phrase: '',
            limit: ids.length,
          ),
          () => repo.applyTasks(ids, TaskAction.today, today: tomorrow),
          onlyOpen: true,
        );
      }, conflictMessage: s.reviewChanged);
      if (!mounted) return;
      setState(() => busy = false);
      if (ok) await dismiss();
    }

    final colors = Theme.of(context).colorScheme;
    final done = items.length - open.length;
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: TaskCardSurface(
        key: const ValueKey('day-review'),
        opacity: widget.cardOpacity,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 4, 4, 4),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(
                    evening
                        ? (open.isEmpty
                              ? Icons.check_circle_outline
                              : Icons.nights_stay_outlined)
                        : Icons.wb_sunny_outlined,
                    color: colors.primary,
                    size: 20,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      evening
                          ? '${s.dayProgress} · $done / ${items.length}'
                          : '${s.dataTasks} · ${open.length}',
                      style: Theme.of(context).textTheme.titleSmall,
                    ),
                  ),
                  IconButton(
                    tooltip: s.close,
                    onPressed: busy ? null : dismiss,
                    icon: const Icon(Icons.close),
                  ),
                ],
              ),
              if (!evening && early > 0)
                Padding(
                  padding: const EdgeInsets.only(left: 4, right: 12),
                  child: Text(
                    '${s.beforeLunch} · $early',
                    style: Theme.of(context).textTheme.bodySmall
                        ?.copyWith(color: colors.onSurfaceVariant),
                  ),
                ),
              if (evening && open.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(left: 4, right: 12, bottom: 4),
                  child: LinearProgressIndicator(
                    value: done / items.length,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
              if (!evening)
                TextButton(
                  onPressed: busy
                      ? null
                      : () async {
                          await dismiss();
                          if (mounted) setState(() => suggesting = true);
                        },
                  child: Text(s.planMorning),
                )
              else if (open.isNotEmpty)
                TextButton(
                  onPressed: busy ? null : moveToTomorrow,
                  child: Text(s.moveTomorrow),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> pickSort() async {
    final s = context.words;
    final choice = await choose(context, s.sortBy, [
      (value: TaskSort.newest, label: s.newest),
      (value: TaskSort.important, label: s.important),
      (value: TaskSort.due, label: s.due),
      (value: TaskSort.title, label: s.byTitle),
      (value: TaskSort.day, label: s.byDay),
      if (widget.scope == TaskScope.inbox || widget.scope == TaskScope.list)
        (value: TaskSort.manual, label: s.manualOrder),
    ]);
    if (choice != null && mounted) {
      setState(() {
        sort = choice;
        limit = pageSize;
      });
    }
  }

  @override
  void initState() {
    super.initState();
    if (widget.compose) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) openComposer();
      });
    }
  }

  void openComposer() {
    showComposer(context, scope: widget.scope, listId: widget.listId);
  }

  @override
  Widget build(BuildContext context) {
    final s = context.words, scope = widget.scope;
    final today =
        ref.watch(todayProvider).asData?.value ?? calendarDay(DateTime.now());
    queryFor(int size) => (
      sort: suggesting ? TaskSort.suggestions : sort,
      query: (
        scope: suggesting ? TaskScope.all : scope,
        listId: widget.listId,
        today: today,
        phrase: phrase.trim().toLowerCase(),
        limit: size + 1,
      ),
    );

    final dashboard = widget.dashboard && !selecting && !suggesting;
    final landscape = SvoiDoDesign.shortLandscape(context);
    final quickAdd =
        !selecting &&
        !suggesting &&
        scope != TaskScope.done &&
        scope != TaskScope.trash &&
        scope != TaskScope.search;
    final deletedLists = scope == TaskScope.trash
        ? ref.watch(deletedListsProvider)
        : null;
    final q = queryFor(limit);
    var rows = ref.watch(tasksInViewProvider(q));
    var visibleLimit = limit;
    // Keep the current slivers mounted until SQLite has the larger page.
    if (rows.isLoading && limit > pageSize) {
      final previous = tasksInViewProvider(queryFor(limit - pageSize));
      if (ref.read(previous.exists)) {
        final current = ref.watch(previous);
        if (current.hasValue) {
          rows = current;
          visibleLimit -= pageSize;
        }
      }
    }
    // An empty day and the inbox do not display personal list names.
    final lists =
        scope == TaskScope.list ||
            (scope != TaskScope.inbox &&
                (rows.asData?.value.any((item) => item.draft.listId != null) ??
                    false))
        ? ref.watch(_listsByIdProvider)
        : const <String, PersonalList>{};
    final name = scope == TaskScope.list
        ? lists[widget.listId]?.name ?? s.list
        : scopeName(s, scope);
    final theme = Theme.of(context);
    final symbol = scope == TaskScope.list
        ? lists[widget.listId]?.symbol ?? ''
        : '';
    final label = suggesting ? s.suggestions : name;
    final heading = SvoiDoDesign.heading(context, label);
    final header = symbol.isEmpty
        ? heading
        : Row(
            children: [
              Flexible(child: heading),
              const SizedBox(width: SvoiDoDesign.compactGap),
              ExcludeSemantics(child: ListSymbol(symbol)),
            ],
          );
    final inline =
        !dashboard &&
        !selecting &&
        !landscape &&
        SvoiDoDesign.fitsToolbar(
          context,
          label,
          actions: suggesting
              ? 1
              : scope == TaskScope.day
              ? 3
              : 2,
          extra: (symbol.isEmpty ? 0.0 : 32.0) + (suggesting ? 56 : 0),
        );
    // Only a transient mode can intercept Back on an inactive tab.
    final intercept =
        TaskPane.of(context)?.id == null &&
        (selecting || suggesting) &&
        TickerMode.valuesOf(context).enabled;
    return PopScope(
      canPop: !intercept,
      onPopInvokedWithResult: (p, _) {
        if (!p && intercept) leaveMode();
      },
      child: GlassScaffold(
        workspace: !widget.dashboard,
        resizeToAvoidBottomInset: scope == TaskScope.search,
        backgroundColor: Colors.transparent,
        appBar: dashboard
            ? null
            : AppBar(
                toolbarHeight: landscape
                    ? kToolbarHeight
                    : SvoiDoDesign.toolbar,
                backgroundColor: Colors.transparent,
                surfaceTintColor: Colors.transparent,
                scrolledUnderElevation: 0,
                leading: selecting || suggesting
                    ? IconButton(
                        tooltip: s.close,
                        onPressed: busy ? null : leaveMode,
                        icon: const Icon(Icons.close),
                      )
                    : null,
                centerTitle: false,
                titleSpacing: 16,
                title: selecting
                    ? Text('${s.selectedLabel} · ${selected.length}')
                    : inline
                    ? header
                    : null,
                actions: [
                  if (selecting)
                    IconButton(
                      tooltip: s.taskDuration,
                      onPressed: selected.isEmpty || busy
                          ? null
                          : () => estimateTime(
                              context,
                              ref.read(databaseProvider),
                              selected.toSet(),
                            ),
                      icon: const Icon(Icons.schedule),
                    ),
                  if (selecting)
                    PopupMenuButton<TaskAction>(
                      popUpAnimationStyle: SvoiDoDesign.menuMotion(context),
                      tooltip: s.more,
                      enabled: selected.isNotEmpty && !busy,
                      onSelected: (action) => apply(action, today),
                      itemBuilder: (_) => [
                        RoundedMenuItem(
                          value: TaskAction.today,
                          child: Text(s.addToday),
                        ),
                        RoundedMenuItem(
                          value: TaskAction.complete,
                          child: Text(s.finish),
                        ),
                        RoundedMenuItem(
                          value: TaskAction.reopen,
                          child: Text(s.reopen),
                        ),
                        RoundedMenuItem(
                          value: TaskAction.important,
                          child: Text(s.markImportant),
                        ),
                        RoundedMenuItem(
                          value: TaskAction.unmark,
                          child: Text(s.unmarkImportant),
                        ),
                        RoundedMenuItem(
                          value: TaskAction.trash,
                          child: Text(s.remove),
                        ),
                      ],
                    )
                  else if (suggesting)
                    IconButton(
                      tooltip: s.selectTasks,
                      onPressed: busy
                          ? null
                          : () => setState(() => selecting = true),
                      icon: const Icon(Icons.checklist),
                    )
                  else ...[
                    if (quickAdd && landscape)
                      IconButton.filled(
                        style: IconButton.styleFrom(
                          foregroundColor: theme.colorScheme.onPrimary,
                        ).copyWith(overlayColor: SvoiDoDesign.touchOverlay),
                        tooltip: s.addTask,
                        icon: const Icon(Icons.add_rounded),
                        onPressed: openComposer,
                      ),
                    if (scope == TaskScope.day)
                      IconButton(
                        tooltip: s.suggestions,
                        onPressed: () => setState(() => suggesting = true),
                        icon: const Icon(Icons.lightbulb_outline),
                      ),
                    IconButton(
                      tooltip: s.sortBy,
                      onPressed: pickSort,
                      icon: Icon(
                        Icons.sort,
                        color: sort == TaskSort.newest
                            ? null
                            : theme.colorScheme.primary,
                      ),
                    ),
                    PopupMenuButton<String>(
                      popUpAnimationStyle: SvoiDoDesign.menuMotion(context),
                      tooltip: s.more,
                      onSelected: (path) {
                        if (path == 'select') {
                          setState(() => selecting = true);
                        } else {
                          context.push(path);
                        }
                      },
                      itemBuilder: (_) => [
                        if (scope != TaskScope.trash &&
                            (rows.asData?.value.isNotEmpty ?? false))
                          RoundedMenuItem(
                            value: 'select',
                            child: ListTile(
                              dense: true,
                              contentPadding: EdgeInsets.zero,
                              leading: const Icon(Icons.checklist),
                              title: Text(s.selectTasks),
                            ),
                          ),
                        RoundedMenuItem(
                          value: widget.listId == null
                              ? '/view/${scope.name}/appearance'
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
                ],
              ),
        bottomNavigationBar: !widget.dashboard && quickAdd && !landscape
            ? SafeArea(
                maintainBottomViewPadding: true,
                top: false,
                child: Padding(
                  padding: SvoiDoDesign.footerPadding,
                  child: Tooltip(
                    message: s.addTask,
                    child: CreateButton(
                      label: s.addTask,
                      onPressed: openComposer,
                    ),
                  ),
                ),
              )
            : null,
        body: SafeArea(
          top: false,
          bottom: false,
          child: CustomScrollView(
            key: widget.dashboard && rows.hasValue
                ? PageStorageKey(widget.listId ?? scope.name)
                : null,
            slivers: glassSlivers([
              if (dashboard && scope != TaskScope.day)
                const SliverToBoxAdapter(child: SizedBox(height: 12))
              else
                SliverPadding(
                  padding: EdgeInsets.fromLTRB(
                    SvoiDoDesign.gutter,
                    SvoiDoDesign.titleInset,
                    SvoiDoDesign.gutter,
                    landscape || inline ? 8 : 16,
                  ),
                  sliver: SliverList.list(
                    children: [
                      if (!dashboard && !inline) header,
                      if (scope == TaskScope.day && !suggesting)
                        Padding(
                          padding: const EdgeInsets.only(top: 8),
                          child: Row(
                            children: [
                              const Icon(
                                Icons.calendar_today_outlined,
                                size: 16,
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  '${s.today}, ${s.dayHeadingDate(DateTime.parse(today))}',
                                  style: theme.textTheme.bodyMedium,
                                ),
                              ),
                            ],
                          ),
                        ),
                      if (scope == TaskScope.day && !selecting && !suggesting)
                        AnimatedSize(
                          alignment: Alignment.topCenter,
                          duration: MediaQuery.disableAnimationsOf(context)
                              ? Duration.zero
                              : const Duration(milliseconds: 160),
                          curve: Curves.easeOutCubic,
                          child:
                              (ref.watch(inputOption('review')).asData?.value ??
                                      false) &&
                                  rows.asData != null &&
                                  rows.requireValue.length <= visibleLimit
                              ? review(today, rows.requireValue)
                              : const SizedBox.shrink(),
                        ),
                      if (scope == TaskScope.search)
                        Padding(
                          padding: const EdgeInsets.only(top: 12),
                          child: TextField(
                            readOnly: selecting,
                            autofocus: true,
                            decoration: InputDecoration(
                              prefixIcon: const Icon(Icons.search),
                              labelText: s.searchHint,
                            ),
                            onChanged: (v) => setState(() {
                              phrase = v;
                              limit = pageSize;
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
                          Semantics(
                            liveRegion: true,
                            child: Text(s.storageError),
                          ),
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
                                      : suggesting
                                      ? s.noSuggestions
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
                  final hasMore = items.length > visibleLimit;
                  final paged = hasMore
                      ? items.sublist(0, visibleLimit)
                      : items;
                  final separateCompleted =
                      scope != TaskScope.done &&
                      scope != TaskScope.trash &&
                      scope != TaskScope.search;
                  // Every SQL ordering starts with completed ASC.
                  final split = separateCompleted
                      ? paged.indexWhere((t) => t.completed)
                      : -1;
                  final active = split < 0 ? paged : paged.sublist(0, split);
                  final done = split < 0
                      ? const <TaskItem>[]
                      : paged.sublist(split);
                  return [
                    if (active.isNotEmpty)
                      group(
                        active,
                        lists,
                        today,
                        more: hasMore && done.isEmpty,
                      ),
                    if (done.isNotEmpty)
                      SliverPadding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: SvoiDoDesign.gutter,
                          vertical: 6,
                        ),
                        sliver: SliverToBoxAdapter(
                          child: ListTile(
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 12,
                            ),
                            onTap: selecting && showCompleted
                                ? null
                                : () => setState(
                                    () => showCompleted = !showCompleted,
                                  ),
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
                      group(done, lists, today),
                    if (hasMore && (done.isEmpty || showCompleted))
                      SliverToBoxAdapter(
                        child: TextButton(
                          onPressed: visibleLimit != limit
                              ? null
                              : () => setState(() => limit += pageSize),
                          child: Text(s.more),
                        ),
                      ),
                    const SliverToBoxAdapter(child: SizedBox(height: 90)),
                  ];
                },
              ),
            ]),
          ),
        ),
      ),
    );
  }

  Widget group(
    List<TaskItem> items,
    Map<String, PersonalList> lists,
    String today, {
    bool more = false,
  }) {
    return SliverPadding(
      padding: const EdgeInsets.symmetric(horizontal: SvoiDoDesign.gutter),
      sliver: SliverList.builder(
        itemCount: items.length,
        itemBuilder: (context, index) {
          final item = items[index];
          final first = index == 0, last = index == items.length - 1;
          final manual = sort == TaskSort.manual && !item.completed;
          final row = _TaskRow(
            suggesting: suggesting,
            selected: selecting ? selected.contains(item.id) : null,
            toggle: () => toggle(item.id),
            trailing: suggesting
                ? IconButton(
                    tooltip: context.words.addToday,
                    icon: const Icon(Icons.add_circle_outline),
                    onPressed: busy
                        ? null
                        : () => apply(TaskAction.today, today, single: item.id),
                  )
                : manual
                ? Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      for (final up in [true, false])
                        IconButton(
                          tooltip: up
                              ? context.words.moveUp
                              : context.words.moveDown,
                          onPressed: (up ? first : last && !more)
                              ? null
                              : () => saveAction(
                                  context,
                                  () => ref
                                      .read(tasksProvider)
                                      .moveTask(item.id, up: up),
                                ),
                          icon: Icon(
                            up ? Icons.arrow_upward : Icons.arrow_downward,
                            size: 18,
                          ),
                        ),
                    ],
                  )
                : null,
            item: item,
            today: today,
            chipSymbol: widget.scope == TaskScope.all
                ? lists[item.draft.listId]?.symbol ?? ''
                : null,
            listName:
                widget.scope == TaskScope.list ||
                    widget.scope == TaskScope.inbox
                ? null
                : item.draft.listId == null
                ? context.words.inbox
                : lists[item.draft.listId]?.name,
          );
          return Padding(
            key: ValueKey(item.id),
            padding: const EdgeInsets.only(bottom: 8),
            child: TaskCardSurface(
              active: TaskPane.of(context)?.id == item.id,
              opacity: widget.cardOpacity,
              child: row,
            ),
          );
        },
      ),
    );
  }
}

class TaskPreviewCard extends StatelessWidget {
  const TaskPreviewCard({
    super.key,
    required this.title,
    required this.completed,
    required this.important,
    required this.opacity,
    required this.onComplete,
    required this.onStar,
  });
  final String title;
  final bool completed, important;
  final int opacity;
  final VoidCallback onComplete, onStar;
  @override
  Widget build(BuildContext context) => TaskCardSurface(
    opacity: opacity,
    child: _TaskRow(
      suggesting: false,
      item: TaskItem(
        id: 'preview',
        draft: TaskDraft(title: title, important: important),
        completed: completed,
        deleted: false,
        created: DateTime(2000),
      ),
      selected: null,
      toggle: onComplete,
      trailing: null,
      today: '',
      listName: null,
      chipSymbol: null,
      previewStar: onStar,
    ),
  );
}

class _TaskRow extends ConsumerWidget {
  final bool suggesting;
  final VoidCallback? previewStar;
  const _TaskRow({
    this.previewStar,
    required this.suggesting,
    required this.item,
    required this.selected,
    required this.toggle,
    required this.trailing,
    required this.today,
    required this.listName,
    required this.chipSymbol,
  });
  final TaskItem item;
  final bool? selected;
  final VoidCallback toggle;
  final Widget? trailing;
  final String today;
  final String? listName, chipSymbol;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = context.words, repo = ref.read(tasksProvider), draft = item.draft;
    final theme = Theme.of(context);
    final ink = theme.colorScheme.onSurfaceVariant;
    final open = TaskPane.of(context)?.open;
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
      borderRadius: SvoiDoDesign.controlRadius,
      onLongPress: item.deleted || previewStar != null ? null : toggle,
      onTap: previewStar != null
          ? toggle
          : selected != null
          ? toggle
          : item.deleted
          ? null
          : open != null
          ? () => open(item.id)
          : () => context.push('/task/${item.id}'),
      child: Padding(
        padding: EdgeInsets.symmetric(
          horizontal: 4,
          vertical: 4.0 + 3 * ReadingLayout.spacingOf(context),
        ),
        child: Row(
          children: [
            if (selected != null)
              Checkbox(
                semanticLabel: draft.title,
                value: selected,
                onChanged: (_) => toggle(),
              )
            else if (item.deleted)
              SizedBox(width: 48, child: Icon(Icons.delete_outline, color: ink))
            else
              Semantics(
                label: draft.title,
                checked: item.completed,
                child: IconButton(
                  tooltip: item.completed ? s.reopen : s.finish,
                  icon: Icon(
                    item.completed
                        ? Icons.check_box_rounded
                        : Icons.check_box_outline_blank_rounded,
                    color: item.completed ? theme.colorScheme.primary : ink,
                  ),
                  onPressed: previewStar != null
                      ? toggle
                      : () => toggleCompletion(context, repo, item),
                ),
              ),
            Expanded(
              child: Padding(
                padding: EdgeInsets.symmetric(
                  vertical: 8.0 + 3 * ReadingLayout.spacingOf(context),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      draft.title,
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w500,
                        letterSpacing: -.2,
                        color: item.completed
                            ? ink
                            : theme.colorScheme.onSurface,
                        decoration: item.completed
                            ? TextDecoration.lineThrough
                            : null,
                      ),
                    ),
                    if (suggesting)
                      Text(_reason(context, draft, today), style: subStyle),
                    if (draft.dueDay != null ||
                        listName != null ||
                        draft.reminder != null ||
                        draft.recurrence != null)
                      Padding(
                        padding: const EdgeInsets.only(top: 3),
                        child: Wrap(
                          spacing: 8,
                          runSpacing: 2,
                          children: [
                            if (chipSymbol case final symbol?)
                              if (listName case final name?)
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 6,
                                    vertical: 2,
                                  ),
                                  decoration: BoxDecoration(
                                    borderRadius: BorderRadius.circular(7),
                                    color: symbolColor(
                                      context,
                                      symbol,
                                    ).withValues(alpha: .12),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      ListSymbol(symbol, size: 14),
                                      const SizedBox(width: 4),
                                      Flexible(
                                        child: Text(
                                          name,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: subStyle?.copyWith(
                                            color: symbolColor(context, symbol),
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                            if (draft.dueDay case final date?)
                              metadata(
                                Icons.event_outlined,
                                date == today
                                    ? s.today
                                    : dateLabel(context, date),
                              ),
                            if (draft.reminder case final time?)
                              Semantics(
                                excludeSemantics: true,
                                label:
                                    '${s.reminder}, ${reminderLabel(context, time)}',
                                child: metadata(
                                  Icons.notifications_none,
                                  TimeOfDay.fromDateTime(DateTime.parse(time))
                                      .format(context),
                                ),
                              ),
                            if (draft.recurrence case final rule?)
                              metadata(
                                Icons.repeat,
                                repeatLabel(context, rule),
                              ),
                            if (listName case final name?)
                              if (chipSymbol == null)
                                metadata(Icons.list_alt_rounded, name),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
            ),
            if (selected == null) ...[
              if (trailing != null)
                trailing!
              else if (item.deleted)
                IconButton(
                  tooltip: s.restore,
                  icon: const Icon(Icons.restore),
                  onPressed: () => saveAction(
                    context,
                    () => repo.setDeleted(item.id, false),
                  ),
                )
              else
                Semantics(
                  label: draft.title,
                  toggled: draft.important,
                  child: IconButton(
                    tooltip: draft.important
                        ? s.unmarkImportant
                        : s.markImportant,
                    icon: Icon(
                      draft.important
                          ? Icons.star_rounded
                          : Icons.star_border_rounded,
                      color: draft.important ? importanceColor(theme) : ink,
                    ),
                    onPressed:
                        previewStar ??
                        () => saveAction(
                          context,
                          () => repo.setImportant(item.id, !draft.important),
                        ),
                  ),
                ),
            ],
          ],
        ),
      ),
    );
  }
}

String _reason(BuildContext context, TaskDraft draft, String today) {
  final s = context.words;
  final due = draft.dueDay;
  if (due != null && due.compareTo(today) < 0) return s.reasonLate;
  if (due == today) return s.reasonDue;
  if (draft.reminder != null &&
      draft.reminder!.compareTo('${today}T23:59') <= 0) {
    return s.reminder;
  }
  if (draft.important) return s.important;
  final date = DateTime.parse(today);
  if (draft.myDay ==
      calendarDay(DateTime(date.year, date.month, date.day - 1))) {
    return s.reasonYesterday;
  }
  if (draft.recurrence != null) return s.reasonRepeat;
  return due == null ? s.reasonOpen : s.tomorrow;
}
