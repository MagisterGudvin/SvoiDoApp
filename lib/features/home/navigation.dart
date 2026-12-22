import 'package:svoido/features/profile/yandex_identity.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:svoido/app/glass.dart';
import 'package:svoido/features/home/tab_preferences.dart';
import 'package:flutter/services.dart';
import 'package:svoido/app/backdrop.dart';
import 'package:flutter/foundation.dart' show kReleaseMode;
import 'package:svoido/features/updates/updates.dart';
import 'package:material_ui/material_ui.dart';
import 'package:svoido/app/design.dart';

class WorkspaceTabs extends ConsumerStatefulWidget {
  const WorkspaceTabs({required this.pages, super.key});
  final List<Widget> pages;
  @override
  ConsumerState<WorkspaceTabs> createState() => WorkspaceTabsState();
}

// List management belongs to the Tasks destination.
double _dockPosition(int index) => index <= 1 ? 0 : (index - 1) / 2;

class WorkspaceTabsState extends ConsumerState<WorkspaceTabs>
    with SingleTickerProviderStateMixin {
  // Each scaffold hosts its own dock. Keep motion alive across page changes.
  late final dock = AnimationController(vsync: this);
  late final AppLifecycleListener lifecycle;
  @override
  void initState() {
    super.initState();
    lifecycle = AppLifecycleListener(onResume: _check);
    WidgetsBinding.instance.addPostFrameCallback((_) => _check());
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (ModalRoute.isCurrentOf(context) == true && hasDeferredUpdate) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (hasDeferredUpdate) _check();
      });
    }
  }

  void _check() {
    if (mounted && (kReleaseMode || hasDeferredUpdate)) checkUpdates(context);
  }

  @override
  void dispose() {
    lifecycle.dispose();
    dock.dispose();
    super.dispose();
  }

  int current = 0;
  final visited = {0};

  void select(int index) {
    if (current == index) return;
    FocusManager.instance.primaryFocus?.unfocus();
    final target = _dockPosition(index);
    if (MediaQuery.disableAnimationsOf(context)) {
      dock.value = target;
    } else {
      dock.animateTo(
        target,
        duration: SvoiDoDesign.tabDuration,
        curve: Curves.ease,
      );
    }
    setState(() {
      current = index;
      visited.add(index);
    });
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: current != 1,
    onPopInvokedWithResult: (p, _) {
      if (!p && current == 1) select(0);
    },
    child: WorkspaceFrame(
      current: current,
      dockPosition: dock.view,
      appearanceId: switch (current) {
        0 => ref.watch(tabsProvider.select((p) => p?.last)) ?? allTab,
        2 => 'view/planned',
        _ => null,
      },
      onSelect: select,
      child: IndexedStack(
        index: current,
        children: [
          for (var i = 0; i < widget.pages.length; i++)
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
  );
}

class WorkspaceFrame extends StatelessWidget {
  const WorkspaceFrame({
    required this.current,
    required this.onSelect,
    required this.child,
    this.inlineInput = false,
    this.appearanceId,
    this.dockPosition,
    super.key,
  });
  final Animation<double>? dockPosition;
  final int current;
  final ValueChanged<int> onSelect;
  final Widget child;
  final bool inlineInput;
  final String? appearanceId;

  @override
  Widget build(BuildContext context) {
    final s = context.words, colors = Theme.of(context).colorScheme;
    final position =
        dockPosition ?? AlwaysStoppedAnimation(_dockPosition(current));
    final tabs = [
      (s.tasksTitle, Icons.check_box_outlined, Icons.check_box_rounded),
      (s.navPlan, Icons.calendar_today_outlined, Icons.calendar_month_rounded),
      (s.profile, null, null),
    ];
    Widget destination(int i, bool compact) {
      final (label, icon, active) = tabs[i];
      final index = i == 0 ? 0 : i + 1;
      final selected = current == index || current == 1 && i == 0;
      final ink = selected
          ? colors.onPrimaryContainer
          : colors.onSurfaceVariant;
      final glyph = index == 3
          ? const ProfileAvatar(dock: true, key: ValueKey('dock-avatar'))
          : Icon(
              selected ? active : icon,
              color: selected ? colors.primary : ink,
              size: 24,
            );
      return Expanded(
        child: Semantics(
          label: compact ? label : null,
          selected: selected,
          button: true,
          child: InkWell(
            key: ValueKey('tab-$index'),
            customBorder: const StadiumBorder(),
            onTap: () => onSelect(index),
            child: compact
                ? Tooltip(
                    message: label,
                    excludeFromSemantics: true,
                    child: SizedBox(
                      height: SvoiDoDesign.tapSize,
                      child: Center(child: glyph),
                    ),
                  )
                : Padding(
                    padding: const EdgeInsets.symmetric(vertical: 6),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        glyph,
                        const SizedBox(height: 2),
                        Text(
                          label,
                          textAlign: TextAlign.center,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 12,
                            height: 1.2,
                            fontWeight: selected
                                ? FontWeight.w700
                                : FontWeight.w500,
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

    // Paint once, including the gaps around the dock and the gesture inset.
    final frame = AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle(
        systemNavigationBarColor: Colors.transparent,
        systemNavigationBarDividerColor: Colors.transparent,
        systemNavigationBarIconBrightness: colors.brightness == Brightness.dark
            ? Brightness.light
            : Brightness.dark,
        systemNavigationBarContrastEnforced: false,
      ),
      child: DayBackdrop(
        listId: appearanceId,
        followTabs: current == 0 && dockPosition != null,
        child: WorkspaceDock(
          dock: Align(
            alignment: Alignment.bottomCenter,
            heightFactor: 1,
            child: SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 440),
                  child: DecoratedBox(
                    key: const ValueKey('workspace-dock'),
                    decoration: ShapeDecoration(
                      color: colors.surfaceContainer,
                      shape: const StadiumBorder(),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(4),
                      child: Stack(
                        children: [
                          Positioned.fill(
                            child: AnimatedBuilder(
                              animation: position,
                              builder: (_, child) => Align(
                                alignment: AlignmentDirectional(
                                  2 * position.value - 1,
                                  0,
                                ),
                                child: child,
                              ),
                              child: FractionallySizedBox(
                                widthFactor: 1 / tabs.length,
                                heightFactor: 1,
                                child: DecoratedBox(
                                  key: const ValueKey('dock-indicator'),
                                  decoration: SvoiDoDesign.tabIndicator(colors),
                                ),
                              ),
                            ),
                          ),
                          Material(
                            type: MaterialType.transparency,
                            child: LayoutBuilder(
                              builder: (context, constraints) {
                                final tabWidth =
                                    constraints.maxWidth / tabs.length;
                                final compact =
                                    MediaQuery.textScalerOf(context).scale(12) *
                                        5.5 >
                                    tabWidth;
                                return Row(
                                  children: [
                                    for (var i = 0; i < tabs.length; i++)
                                      destination(i, compact),
                                  ],
                                );
                              },
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
          child: child,
        ),
      ),
    );
    return inlineInput ? frame : _StableWorkspace(child: frame);
  }
}

// Input in these tabs lives on modal routes. Only the overlay should follow
// the keyboard. Keep the gesture inset even while Android reports zero padding.
class _StableWorkspace extends StatelessWidget {
  const _StableWorkspace({required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    return MediaQuery(
      data: media.copyWith(
        padding: media.padding.copyWith(bottom: media.viewPadding.bottom),
        viewInsets: media.viewInsets.copyWith(bottom: 0),
      ),
      child: child,
    );
  }
}
