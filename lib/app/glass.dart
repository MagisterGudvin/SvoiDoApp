import 'dart:ui' show ImageFilter;

import 'package:material_ui/material_ui.dart';

/// The active scaffold lays out the dock with its own actions so the scroll
/// view gets their real combined height, including system and text insets.
class WorkspaceDock extends InheritedWidget {
  const WorkspaceDock({required this.dock, required super.child, super.key});
  final Widget dock;
  @override
  bool updateShouldNotify(WorkspaceDock old) => old.dock != dock;
}

class GlassScaffold extends StatelessWidget {
  const GlassScaffold({
    required this.body,
    this.appBar,
    this.strip,
    this.backgroundColor,
    this.bottomNavigationBar,
    this.resizeToAvoidBottomInset,
    this.workspace = false,
    super.key,
  });
  final Widget body;
  final PreferredSizeWidget? appBar;
  final Widget? strip, bottomNavigationBar;
  final Color? backgroundColor;
  final bool? resizeToAvoidBottomInset;
  final bool workspace;

  @override
  Widget build(BuildContext context) {
    final dock = workspace
        ? context.dependOnInheritedWidgetOfExactType<WorkspaceDock>()?.dock
        : null;
    final header = appBar, footer = bottomNavigationBar;
    final hasBottom = dock != null || footer != null;
    return Scaffold(
      backgroundColor: backgroundColor,
      resizeToAvoidBottomInset: resizeToAvoidBottomInset,
      extendBody: hasBottom,
      extendBodyBehindAppBar: header != null,
      appBar: header == null
          ? null
          : PreferredSize(
              preferredSize: Size.fromHeight(
                header.preferredSize.height +
                    (strip == null
                        ? 0
                        : MediaQuery.textScalerOf(context)
                              .scale(52)
                              .clamp(64.0, 160.0)),
              ),
              child: GlassPanel(
                child: strip == null
                    ? header
                    : Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          SizedBox(
                            height:
                                header.preferredSize.height +
                                MediaQuery.paddingOf(context).top,
                            child: header,
                          ),
                          SafeArea(top: false, bottom: false, child: strip!),
                        ],
                      ),
              ),
            ),
      body: _PanelScrollScope(child: body),
      bottomNavigationBar: !hasBottom
          ? null
          : GlassPanel(
              bottom: true,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (footer != null)
                    if (dock == null)
                      footer
                    else
                      MediaQuery.removePadding(
                        context: context,
                        removeBottom: true,
                        child: footer,
                      ),
                  ?dock,
                ],
              ),
            ),
    );
  }
}

/// Only the two edge bands sample the backdrop. Text and controls paint last.
class GlassPanel extends StatelessWidget {
  const GlassPanel({required this.child, this.bottom = false, super.key});
  final Widget child;
  final bool bottom;
  static final _blur = ImageFilter.blur(sigmaX: 10, sigmaY: 10);
  @override
  Widget build(BuildContext context) {
    final tint = Theme.of(context).colorScheme.surface;
    return ClipRect(
      child: BackdropFilter(
        filter: _blur,
        enabled: !MediaQuery.highContrastOf(context),
        child: DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: bottom ? Alignment.bottomCenter : Alignment.topCenter,
              end: bottom ? Alignment.topCenter : Alignment.bottomCenter,
              colors: MediaQuery.highContrastOf(context)
                  ? [tint, tint]
                  : [tint.withValues(alpha: .77), tint.withValues(alpha: .44)],
            ),
          ),
          child: child,
        ),
      ),
    );
  }
}

List<Widget> glassSlivers(List<Widget> slivers) => [
  SliverSafeArea(
    left: false,
    right: false,
    sliver: SliverMainAxisGroup(slivers: slivers),
  ),
];

/// Scaffold publishes the actual panel heights through MediaQuery. Preserve
/// horizontal safe areas and put the vertical padding inside the scroll extent.
class GlassBody extends StatelessWidget {
  const GlassBody({required this.builder, super.key});
  final Widget Function(EdgeInsets insets) builder;
  @override
  Widget build(BuildContext context) {
    final insets = MediaQuery.paddingOf(context);
    return SafeArea(
      top: false,
      bottom: false,
      child: builder(EdgeInsets.only(top: insets.top, bottom: insets.bottom)),
    );
  }
}

/// Keep editor fields and provider subscriptions in the owning build method
/// when only the keyboard or panel height changes.
class GlassList extends StatelessWidget {
  const GlassList({required this.padding, required this.children, super.key});
  final EdgeInsets padding;
  final List<Widget> children;
  @override
  Widget build(BuildContext context) => GlassBody(
    builder: (insets) =>
        ListView(padding: insets + padding, children: children),
  );
}

/// Scrollable.ensureVisible normally aligns to the very top of the viewport.
/// Reveal focused controls in the clear space between the two panels instead.
class _PanelScrollScope extends StatefulWidget {
  const _PanelScrollScope({required this.child});
  final Widget child;
  @override
  State<_PanelScrollScope> createState() => _PanelScrollScopeState();
}

class _PanelScrollScopeState extends State<_PanelScrollScope> {
  final controller = _PanelController();
  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    controller.insets = MediaQuery.paddingOf(context);
    return PrimaryScrollController(controller: controller, child: widget.child);
  }
}

class _PanelController extends ScrollController {
  EdgeInsets insets = EdgeInsets.zero;
  @override
  ScrollPosition createScrollPosition(
    ScrollPhysics physics,
    ScrollContext context,
    ScrollPosition? oldPosition,
  ) => _PanelPosition(
    physics: physics,
    context: context,
    oldPosition: oldPosition,
    owner: this,
  );
}

class _PanelPosition extends ScrollPositionWithSingleContext {
  _PanelPosition({
    required super.physics,
    required super.context,
    super.oldPosition,
    required this.owner,
  });
  final _PanelController owner;
  @override
  Future<void> ensureVisible(
    RenderObject object, {
    double alignment = 0,
    Duration duration = Duration.zero,
    Curve curve = Curves.ease,
    ScrollPositionAlignmentPolicy alignmentPolicy =
        ScrollPositionAlignmentPolicy.explicit,
    RenderObject? targetRenderObject,
  }) {
    final insets = owner.insets;
    final space = viewportDimension - object.paintBounds.height;
    if (space > 0 &&
        axisDirection == AxisDirection.down &&
        alignmentPolicy == ScrollPositionAlignmentPolicy.explicit) {
      alignment = space > insets.vertical
          ? (insets.top + alignment * (space - insets.vertical)) / space
          : .5;
    }
    return super.ensureVisible(
      object,
      alignment: alignment,
      duration: duration,
      curve: curve,
      alignmentPolicy: alignmentPolicy,
      targetRenderObject: targetRenderObject,
    );
  }
}
