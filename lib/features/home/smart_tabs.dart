import 'package:svoido/app/backdrop.dart';
import 'package:svoido/app/glass.dart';
import 'package:svoido/features/home/tab_menu.dart';
import 'package:svoido/features/tasks/composer.dart';
import 'package:svoido/app/common.dart';
import 'package:flutter/foundation.dart' show listEquals;
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:svoido/app/design.dart';
import 'package:svoido/app/providers.dart';
import 'package:svoido/features/home/home.dart';
import 'package:svoido/features/home/list_symbols.dart';
import 'package:svoido/features/home/tab_preferences.dart';
import 'package:svoido/features/home/tab_settings.dart';
import 'package:svoido/features/tasks/task.dart';
import 'package:svoido/features/tasks/task_list.dart';

class SmartTabs extends ConsumerStatefulWidget {
  const SmartTabs({required this.onManage, required this.page, super.key});
  final VoidCallback onManage;
  final Widget Function(
    TaskScope,
    String?,
    GlobalKey<TaskViewState>,
    TaskViewMemory,
  )
  page;
  @override
  ConsumerState<SmartTabs> createState() => SmartTabsState();
}

class SmartTabsState extends ConsumerState<SmartTabs>
    with TickerProviderStateMixin {
  final stripScroll = TabBarScrollController();
  TabController? controller;
  int? animatingTo;
  int pageRevision = 0;
  List<String> ids = [];
  final keys = <String, GlobalKey<TaskViewState>>{};
  final memory = <String, TaskViewMemory>{};
  String? active, pending;

  @override
  void dispose() {
    controller?.dispose();
    stripScroll.dispose();
    super.dispose();
  }

  void remember() {
    final id = active!;
    if (ref.read(tabsProvider)?.last != id) {
      ref.read(tabsProvider.notifier).edit((p) => p.last = id);
    }
  }

  void changed() {
    final c = controller!;
    if (c.indexIsChanging) {
      // A reversal before the first tick can finish without another animation
      // tick. Rebind the pager to the last tap instead of finishing the old trip.
      if (animatingTo != null && animatingTo != c.index) {
        setState(() => pageRevision++);
      }
      animatingTo = c.index;
      return;
    }
    animatingTo = null;
    if (c.offset.abs() > .001 || active == ids[c.index]) {
      return;
    }
    setState(() => active = ids[c.index]);
    remember();
  }

  void configure(TabPreferences prefs, Map<String, PersonalList> lists) {
    final next = prefs.arrange(lists.keys);
    final target = next.contains(pending)
        ? pending
        : active ?? (next.contains(prefs.start) ? prefs.start : prefs.last);
    if (target == pending) pending = null;
    final id = next.contains(target) ? target! : allTab;
    final duration = MediaQuery.disableAnimationsOf(context)
        ? const Duration(milliseconds: 1)
        : SvoiDoDesign.tabDuration;
    if (listEquals(ids, next) &&
        active == id &&
        controller?.animationDuration == duration) {
      return;
    }
    controller?.dispose();
    animatingTo = null;
    ids = next;
    active = id;
    bool removed(String key) =>
        !systemTabs.contains(key) && !lists.containsKey(key);
    keys.removeWhere((k, _) => removed(k));
    memory.removeWhere((k, _) => removed(k));
    controller = TabController(
      length: ids.length,
      vsync: this,
      initialIndex: ids.indexOf(id),
      animationDuration: duration,
    )..addListener(changed);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        ref.read(tabMotionProvider).value = (controller: controller!, ids: ids);
        remember();
      }
    });
  }

  void selectCreated(String id) => setState(() => pending = id);
  Future<void> create() async {
    final id = await showListEditor(context, group: false);
    if (mounted && id != null) selectCreated(id);
  }

  Future<void> menu(BuildContext anchor, String id, PersonalList? item) async {
    final s = context.words, colors = Theme.of(context).colorScheme;
    final box = anchor.findRenderObject()! as RenderBox;
    final overlay =
        Overlay.of(context).context.findRenderObject()! as RenderBox;
    final tab = box.localToGlobal(Offset.zero, ancestor: overlay) & box.size;
    final pinned = ref.read(tabsProvider)!.pinned.contains(id);
    HapticFeedback.selectionClick();
    RoundedMenuItem<String> entry(String value, String label, IconData icon) {
      final color = value == 'delete' ? colors.error : colors.onSurface;
      return RoundedMenuItem(
        value: value,
        child: Row(
          children: [
            Icon(icon, color: color, size: 21),
            const SizedBox(width: 12),
            Flexible(
              child: Text(label, style: TextStyle(color: color)),
            ),
          ],
        ),
      );
    }

    final choice = await showTabMenu(context, tab, [
      if (item != null) ...[
        entry('edit', s.tabRename, Icons.edit_outlined),
        entry('icon', s.tabIcon, Icons.palette_outlined),
      ],
      if (id != allTab)
        entry('pin', pinned ? s.tabsUnpin : s.tabsPin, Icons.push_pin_outlined),
      entry('order', s.tabsOrder, Icons.swap_vert),
      entry('new', s.newList, Icons.add),
      if (item != null) entry('delete', s.deleteList, Icons.delete_outline),
    ]);
    if (!mounted) return;
    switch (choice) {
      case 'edit':
        await showListEditor(context, group: false, item: item);
      case 'icon':
        final symbol = await chooseSymbol(context, item!.symbol);
        if (mounted && symbol != null) {
          await saveAction(
            context,
            () => ref
                .read(tasksProvider)
                .updateList(item, item.name, symbol, item.groupId),
          );
        }
      case 'pin':
        ref
            .read(tabsProvider.notifier)
            .edit((p) => pinned ? p.pinned.remove(id) : p.pinned.add(id));
      case 'order':
        tabSettings(context);
      case 'new':
        create();
      case 'delete':
        await confirmListDeletion(context, ref, item!);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = context.words;
    final prefs = ref.watch(tabsProvider), result = ref.watch(listsProvider);
    if (result.hasError) {
      return Center(
        child: TextButton(
          onPressed: () => ref.invalidate(listsProvider),
          child: Text(s.retry),
        ),
      );
    }
    if (prefs == null || !result.hasValue) {
      return const Center(child: CircularProgressIndicator());
    }
    final lists = {for (final item in result.requireValue) item.id: item};
    configure(prefs, lists);
    final c = controller!, id = active!, scope = tabScope(id);
    TaskViewState? current() => keys[id]?.currentState;
    void compose() {
      final target = ids[c.index];
      if (target == id && current() != null) {
        current()!.openComposer();
        return;
      }
      showComposer(context, scope: tabScope(target), listId: lists[target]?.id);
    }

    final short = SvoiDoDesign.shortLandscape(context);
    final modal = current()?.selecting == true || current()?.suggesting == true;
    return GlassScaffold(
      workspace: true,
      backgroundColor: Colors.transparent,
      bottomNavigationBar: short || modal
          ? null
          : SafeArea(
              top: false,
              maintainBottomViewPadding: true,
              child: Padding(
                padding: SvoiDoDesign.footerPadding,
                child: Tooltip(
                  message: s.addTask,
                  child: CreateButton(label: s.addTask, onPressed: compose),
                ),
              ),
            ),
      appBar: modal
          ? null
          : AppBar(
              toolbarHeight: short ? kToolbarHeight : SvoiDoDesign.toolbar,
              backgroundColor: Colors.transparent,
              scrolledUnderElevation: 0,
              automaticallyImplyLeading: false,
              title: Text(
                s.tasksTitle,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: SvoiDoDesign.screenTitle,
              ),
              actions: [
                if (short)
                  IconButton(
                    tooltip: s.addTask,
                    onPressed: compose,
                    icon: const Icon(Icons.add),
                  ),
                IconButton(
                  tooltip: s.search,
                  onPressed: () => context.push('/view/search'),
                  icon: const Icon(Icons.search),
                ),
                PopupMenuButton<String>(
                  key: const ValueKey("tasks-more"),
                  tooltip: s.more,
                  popUpAnimationStyle: SvoiDoDesign.menuMotion(context),
                  onSelected: (action) {
                    switch (action) {
                      case 'manage':
                        widget.onManage();
                      case 'new':
                        create();
                      case 'order':
                        tabSettings(context);
                      case 'sort':
                        current()?.pickSort();
                      case 'select':
                        current()?.selectTasks();
                      case 'suggest':
                        current()?.suggest();
                      case 'appearance':
                        context.push(
                          lists.containsKey(id)
                              ? '/list/$id/appearance'
                              : '/$id/appearance',
                        );
                    }
                  },
                  itemBuilder: (_) => [
                    RoundedMenuItem(
                      key: const ValueKey('manage-lists'),
                      value: 'manage',
                      child: Text(s.listsMenu),
                    ),
                    RoundedMenuItem(value: 'new', child: Text(s.newList)),
                    RoundedMenuItem(value: 'order', child: Text(s.tabsTitle)),
                    RoundedMenuItem(value: 'sort', child: Text(s.sortBy)),
                    RoundedMenuItem(
                      value: 'select',
                      child: Text(s.selectTasks),
                    ),
                    if (scope == TaskScope.day)
                      RoundedMenuItem(
                        value: 'suggest',
                        child: Text(s.suggestions),
                      ),
                    RoundedMenuItem(
                      value: 'appearance',
                      child: Text(s.appearance),
                    ),
                  ],
                ),
              ],
            ),
      strip: modal
          ? null
          : Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: Material(
                color: Theme.of(context).colorScheme.surfaceContainer
                    .withValues(alpha: .72),
                shape: const StadiumBorder(),
                clipBehavior: Clip.antiAlias,
                child: Row(
                  children: [
                    Expanded(
                      child: _Strip(
                        scroll: stripScroll,
                        controller: c,
                        ids: ids,
                        lists: lists,
                        prefs: prefs,
                        menu: menu,
                      ),
                    ),
                    IconButton(
                      tooltip: s.newList,
                      onPressed: create,
                      icon: const Icon(Icons.add),
                    ),
                  ],
                ),
              ),
            ),
      body: TabBarView(
        key: ValueKey((c, pageRevision)),
        physics: modal ? const NeverScrollableScrollPhysics() : null,
        controller: c,
        children: [
          for (final key in ids)
            KeyedSubtree(
              key: ValueKey(key),
              child: widget.page(
                tabScope(key),
                lists[key]?.id,
                keys.putIfAbsent(key, () => GlobalKey<TaskViewState>()),
                memory.putIfAbsent(
                  key,
                  () => TaskViewMemory(() {
                    if (mounted && active == key) setState(() {});
                  }),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _Strip extends ConsumerWidget {
  final TabBarScrollController scroll;
  const _Strip({
    required this.scroll,
    required this.controller,
    required this.ids,
    required this.lists,
    required this.prefs,
    required this.menu,
  });
  final TabController controller;
  final List<String> ids;
  final Map<String, PersonalList> lists;
  final TabPreferences prefs;
  final void Function(BuildContext, String, PersonalList?) menu;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = context.words, colors = Theme.of(context).colorScheme;
    final today =
        ref.watch(todayProvider).asData?.value ?? calendarDay(DateTime.now());
    final counts = prefs.counts
        ? ref.watch(countsProvider(today)).asData?.value
        : null;
    final selectedInk = Color.lerp(
      colors.primary,
      colors.onSurface,
      colors.brightness == Brightness.dark ? 0.26 : 0.15,
    )!;
    return TabBar(
      scrollController: scroll,
      onTap: (_) {
        // Flutter ignores hits while centering the selected label. Allow
        // another tap to interrupt this animation, leaving flings unchanged.
        if (scroll.hasClients && controller.indexIsChanging) {
          scroll.position.context.setIgnorePointer(false);
        }
      },
      controller: controller,
      isScrollable: true,
      tabAlignment: TabAlignment.start,
      labelPadding: const EdgeInsets.symmetric(horizontal: 12),
      labelColor: selectedInk,
      unselectedLabelColor: colors.onSurfaceVariant,
      labelStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
      unselectedLabelStyle: const TextStyle(
        fontWeight: FontWeight.w500,
        fontSize: 15,
      ),
      dividerHeight: 0,
      splashBorderRadius: BorderRadius.circular(40),
      indicatorSize: TabBarIndicatorSize.tab,
      indicatorPadding: const EdgeInsets.fromLTRB(4, 4, 4, 6),
      indicator: SvoiDoDesign.tabIndicator(colors),
      indicatorAnimation: TabIndicatorAnimation.linear,
      tabs: [
        for (final (index, id) in ids.indexed)
          Builder(
            builder: (anchor) {
              final list = lists[id], scope = tabScope(id);
              final title =
                  list?.name ?? (id == allTab ? s.allTab : scopeName(s, scope));
              final count = counts?[list?.id ?? scope.name] ?? 0;
              return GestureDetector(
                key: ValueKey('smart-$id'),
                behavior: HitTestBehavior.opaque,
                onLongPress: () => menu(anchor, id, list),
                child: Semantics(
                  label: count > 0 ? '$title, $count' : title,
                  excludeSemantics: true,
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(
                      minHeight: 50,
                      minWidth: SvoiDoDesign.tapSize,
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        if (prefs.icons) ...[
                          if (list != null)
                            ListSymbol(list.symbol, size: 17)
                          else
                            Icon(switch (scope) {
                              TaskScope.day => Icons.wb_sunny_outlined,
                              TaskScope.important => Icons.star_outline,
                              TaskScope.planned =>
                                Icons.calendar_month_outlined,
                              _ => Icons.layers_outlined,
                            }, size: 17),
                          const SizedBox(width: 5),
                        ],
                        ConstrainedBox(
                          constraints: BoxConstraints(
                            maxWidth: MediaQuery.sizeOf(context).width * .46,
                          ),
                          child: Text(
                            title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        if (count > 0) ...[
                          const SizedBox(width: 5),
                          AnimatedBuilder(
                            animation: controller.animation!,
                            builder: (context, _) {
                              final position = controller.animation!.value;
                              final distance =
                                  (controller.index - controller.previousIndex)
                                      .abs();
                              final progress =
                                  controller.indexIsChanging && distance > 1
                                  ? (index == controller.index ||
                                            index == controller.previousIndex
                                        ? 1 -
                                              (position - index).abs() /
                                                  distance
                                        : 0.0)
                                  : 1 - (position - index).abs();
                              final weight = progress.clamp(0.0, 1.0);
                              final fill = Color.lerp(
                                colors.surfaceContainerHighest,
                                colors.primary,
                                weight,
                              )!;
                              // Interpolating both inks can make the number invisible mid-swipe.
                              final ink = weight == 0
                                  ? colors.onSurfaceVariant
                                  : weight == 1
                                  ? colors.onPrimary
                                  : fill.computeLuminance() > .179
                                  ? Colors.black
                                  : Colors.white;
                              return Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 6,
                                  vertical: 2,
                                ),
                                decoration: ShapeDecoration(
                                  shape: const StadiumBorder(),
                                  color: fill,
                                ),
                                child: Text(
                                  count > 99 ? '99+' : '$count',
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                    color: ink,
                                  ),
                                ),
                              );
                            },
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
      ],
    );
  }
}
