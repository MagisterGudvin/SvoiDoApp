import 'package:svoido/features/home/task_pane.dart';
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

typedef DockSelection = void Function(int index, ColorScheme visibleColors);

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
  late final dock = AnimationController(vsync: this, value: 1);
  double startPosition = 0;
  ColorScheme? startColors;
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

  final layout = GlobalKey<AdaptiveWorkspaceState>();
  int current = 0;
  final visited = {0};

  void select(int index, [ColorScheme? visibleColors]) {
    if (current == index) return;
    final state = layout.currentState;
    if (state?.session != null) {
      state!.close().then((ok) {
        if (ok && mounted) select(index, visibleColors);
      });
      return;
    }
    FocusManager.instance.primaryFocus?.unfocus();
    // A second tap can interrupt either direction, even at the target position.
    startPosition += (_dockPosition(current) - startPosition) * dock.value;
    startColors = visibleColors;
    if (MediaQuery.disableAnimationsOf(context)) {
      dock.value = 1;
    } else {
      dock.value = 0;
      dock.animateTo(1, duration: SvoiDoDesign.tabDuration, curve: Curves.ease);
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
    child: AdaptiveWorkspace(
      key: layout,
      current: current,
      child: WorkspaceFrame(
        current: current,
        dockMotion: (
          progress: dock.view,
          from: startPosition,
          colors: startColors,
        ),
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
    this.dockMotion,
    super.key,
  });
  final ({Animation<double> progress, double from, ColorScheme? colors})?
  dockMotion;
  final int current;
  final DockSelection onSelect;
  final Widget child;
  final bool inlineInput;
  final String? appearanceId;

  // Resolve the palette inside the active scaffold. The task tab theme
  // already tracks the finger, so it needs no second implicit animation.
  Widget _dock(BuildContext context, Widget? _) {
    final target = Theme.of(context).colorScheme;
    final motion = dockMotion;
    final t = motion?.progress.value ?? 1.0;
    final from = motion?.colors;
    final colors = from == null || t == 1 || from == target
        ? target
        : ColorScheme.lerp(from, target, t);
    final end = _dockPosition(current);
    final position = end + ((motion?.from ?? end) - end) * (1 - t);
    final s = context.words;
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
            onTap: () => onSelect(index, colors),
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

    return Align(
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
                      child: Align(
                        alignment: AlignmentDirectional(2 * position - 1, 0),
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
                          final tabWidth = constraints.maxWidth / tabs.length;
                          final compact =
                              MediaQuery.textScalerOf(context).scale(12) * 5.5 >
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
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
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
        followTabs: current == 0 && dockMotion != null,
        child: WorkspaceDock(
          dock: Builder(
            builder: (context) {
              final motion = dockMotion;
              if (motion == null || !TickerMode.valuesOf(context).enabled) {
                return _dock(context, null);
              }
              return AnimatedBuilder(
                animation: motion.progress,
                builder: _dock,
              );
            },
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
