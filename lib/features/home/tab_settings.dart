import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:svoido/app/glass.dart';
import 'package:svoido/app/common.dart';
import 'package:svoido/app/design.dart';
import 'package:svoido/app/providers.dart';
import 'package:svoido/features/home/list_symbols.dart';
import 'package:svoido/features/home/tab_preferences.dart';

void tabSettings(BuildContext context) => Navigator.push(
  context,
  MaterialPageRoute(builder: (_) => const TabSettings()),
);

class TabSettings extends ConsumerStatefulWidget {
  const TabSettings({super.key});
  @override
  ConsumerState<TabSettings> createState() => _TabSettingsState();
}

class _TabSettingsState extends ConsumerState<TabSettings> {
  String query = '';
  @override
  Widget build(BuildContext context) {
    final s = context.words, prefs = ref.watch(tabsProvider);
    final result = ref.watch(listsProvider);
    final lists = result.asData?.value;
    if (prefs == null || lists == null) {
      return Scaffold(
        appBar: AppBar(title: Text(s.tabsTitle)),
        body: LoadView(
          value: result,
          onRetry: () => ref.invalidate(listsProvider),
          data: (_) => const Center(child: CircularProgressIndicator()),
        ),
      );
    }
    final byId = {for (final list in lists) list.id: list};
    String name(String id) =>
        byId[id]?.name ??
        (id == allTab ? s.allTab : scopeName(s, tabScope(id)));
    final ids = prefs.arrange(byId.keys, includeHidden: true);
    final visible = prefs.arrange(byId.keys);
    final shown = query.isEmpty
        ? ids
        : ids.where((id) => name(id).toLowerCase().contains(query)).toList();
    final edit = ref.read(tabsProvider.notifier).edit;
    void move(int from, int to) {
      if (to < 1 || from == 0 || to >= ids.length || from == to) return;
      final order = [...ids];
      final id = order.removeAt(from);
      order.insert(to, id);
      edit((p) {
        if (p.pinned.contains(ids[to])) {
          p.pinned.add(id);
        } else {
          p.pinned.remove(id);
        }
        p.order
          ..clear()
          ..addAll(order);
      });
    }

    return GlassScaffold(
      appBar: AppBar(title: Text(s.tabsTitle)),
      body: GlassBody(
        builder: (insets) => ReorderableListView.builder(
          padding: insets,
          buildDefaultDragHandles: false,
          header: Column(
            children: [
              SwitchListTile(
                title: Text(s.tabCounts),
                value: prefs.counts,
                onChanged: (v) => edit((p) => p.counts = v),
              ),
              SwitchListTile(
                title: Text(s.tabIcons),
                value: prefs.icons,
                onChanged: (v) => edit((p) => p.icons = v),
              ),
              ListTile(
                title: Text(s.tabStart),
                subtitle: Text(
                  visible.contains(prefs.start)
                      ? name(prefs.start!)
                      : s.tabRecent,
                ),
                onTap: () async {
                  final choice = await choose(context, s.tabStart, [
                    (value: '', label: s.tabRecent),
                    for (final id in visible) (value: id, label: name(id)),
                  ]);
                  if (choice != null && mounted) {
                    edit((p) => p.start = choice.isEmpty ? null : choice);
                  }
                },
              ),
              Padding(
                padding: const EdgeInsets.all(12),
                child: TextField(
                  decoration: InputDecoration(
                    prefixIcon: const Icon(Icons.search),
                    labelText: s.findList,
                  ),
                  onChanged: (v) =>
                      setState(() => query = v.trim().toLowerCase()),
                ),
              ),
            ],
          ),
          itemCount: shown.length,
          onReorderItem: move,
          itemBuilder: (context, i) {
            final id = shown[i],
                hidden = prefs.hidden.contains(id),
                pinned = prefs.pinned.contains(id);
            return Row(
              key: ValueKey('order-$id'),
              children: [
                if (id != allTab && query.isEmpty)
                  ReorderableDragStartListener(
                    index: i,
                    child: Tooltip(
                      message: s.tabsOrder,
                      child: const SizedBox.square(
                        dimension: SvoiDoDesign.tapSize,
                        child: Icon(Icons.drag_handle),
                      ),
                    ),
                  )
                else
                  const SizedBox(width: 16),
                if (byId[id] case final list?)
                  ListSymbol(list.symbol, size: 18),
                const SizedBox(width: 8),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    child: Text(
                      name(id),
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ),
                if (id != allTab) ...[
                  IconButton(
                    tooltip: hidden ? s.tabShow : s.tabHide,
                    icon: Icon(
                      hidden
                          ? Icons.visibility_off_outlined
                          : Icons.visibility_outlined,
                    ),
                    onPressed: () => edit((p) {
                      if (hidden) {
                        p.hidden.remove(id);
                      } else {
                        p.hidden.add(id);
                        if (p.start == id) p.start = null;
                      }
                    }),
                  ),
                  PopupMenuButton<String>(
                    tooltip: s.more,
                    icon: Icon(pinned ? Icons.push_pin : Icons.more_vert),
                    itemBuilder: (_) => [
                      RoundedMenuItem(
                        value: 'pin',
                        child: Text(pinned ? s.tabsUnpin : s.tabsPin),
                      ),
                      if (query.isEmpty && i > 1)
                        RoundedMenuItem(value: 'up', child: Text(s.moveUp)),
                      if (query.isEmpty && i < shown.length - 1)
                        RoundedMenuItem(value: 'down', child: Text(s.moveDown)),
                    ],
                    onSelected: (value) {
                      if (value == 'pin') {
                        edit(
                          (p) =>
                              pinned ? p.pinned.remove(id) : p.pinned.add(id),
                        );
                      } else {
                        move(i, value == 'up' ? i - 1 : i + 1);
                      }
                    },
                  ),
                ],
              ],
            );
          },
        ),
      ),
    );
  }
}
