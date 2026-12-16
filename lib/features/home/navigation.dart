import 'package:material_ui/material_ui.dart';
import 'package:svoido/app/design.dart';

class WorkspaceTabs extends StatefulWidget {
  const WorkspaceTabs({required this.pages, super.key});
  final List<Widget> pages;
  @override
  State<WorkspaceTabs> createState() => _WorkspaceTabsState();
}

class _WorkspaceTabsState extends State<WorkspaceTabs> {
  int current = 0;
  final visited = {0};

  @override
  Widget build(BuildContext context) {
    final s = context.words, colors = Theme.of(context).colorScheme;
    final tabs = [
      (s.day, Icons.home_outlined, Icons.home_rounded),
      (s.navLists, Icons.format_list_bulleted_rounded, Icons.view_list_rounded),
      (s.navPlan, Icons.calendar_today_outlined, Icons.calendar_month_rounded),
      (s.settings, Icons.settings_outlined, Icons.settings_rounded),
    ];
    Widget destination(int i) {
      final (label, icon, active) = tabs[i];
      final selected = current == i;
      final ink = selected ? colors.primary : colors.onSurfaceVariant;
      return Expanded(
        child: Semantics(
          selected: selected,
          button: true,
          child: InkWell(
            key: ValueKey('tab-$i'),
            onTap: () {
              if (current == i) return;
              FocusManager.instance.primaryFocus?.unfocus();
              setState(() {
                current = i;
                visited.add(i);
              });
            },
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  AnimatedContainer(
                    duration: MediaQuery.disableAnimationsOf(context)
                        ? Duration.zero
                        : SvoiDoDesign.microDuration,
                    curve: SvoiDoDesign.easing,
                    width: 48,
                    height: 32,
                    decoration: BoxDecoration(
                      color: selected
                          ? colors.primaryContainer
                          : Colors.transparent,
                      borderRadius: SvoiDoDesign.tileRadius,
                    ),
                    child: Icon(
                      selected ? active : icon,
                      color: selected ? colors.onPrimaryContainer : ink,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    label,
                    textAlign: TextAlign.center,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 12,
                      height: 1.2,
                      fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                      color: ink,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }

    return Material(
      color: colors.surface,
      child: Column(
        children: [
          Expanded(
            child: MediaQuery.removePadding(
              context: context,
              removeBottom: true,
              child: IndexedStack(
                index: current,
                children: [
                  for (var i = 0; i < tabs.length; i++)
                    if (!visited.contains(i))
                      const SizedBox.shrink()
                    else
                      HeroMode(
                        enabled: i == current,
                        child: TickerMode(
                          enabled: i == current,
                          child: ExcludeFocus(
                            excluding: i != current,
                            child: widget.pages[i],
                          ),
                        ),
                      ),
                ],
              ),
            ),
          ),
          if (MediaQuery.viewInsetsOf(context).bottom == 0)
            Material(
              color: colors.surfaceContainer,
              shape: const RoundedRectangleBorder(
                borderRadius: BorderRadius.vertical(
                  top: SvoiDoDesign.panelCorner,
                ),
              ),
              child: SafeArea(
                top: false,
                child: Row(
                  children: [
                    for (var i = 0; i < tabs.length; i++) destination(i),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}
