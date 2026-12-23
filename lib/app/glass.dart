import 'dart:ui' as ui show Gradient, ImageFilter;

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
    this.shadeFooter = false,
    super.key,
  });
  final Widget body;
  final PreferredSizeWidget? appBar;
  final Widget? strip, bottomNavigationBar;
  final Color? backgroundColor;
  final bool? resizeToAvoidBottomInset;
  final bool workspace, shadeFooter;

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
      body: _PanelScrollScope(hasHeader: header != null, child: body),
      bottomNavigationBar: !hasBottom
          ? null
          : GlassPanel(
              bottom: true,
              dockShade: dock != null || shadeFooter,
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

/// Paint the controls above the filter so their glyphs stay sharp. The feather
/// extends into the viewport without taking space or intercepting scrolls.
class GlassPanel extends StatelessWidget {
  const GlassPanel({
    required this.child,
    this.bottom = false,
    this.dockShade = false,
    super.key,
  });
  final Widget child;
  final bool bottom;
  final bool dockShade;
  static final _blur = ui.ImageFilter.blur(sigmaX: 9, sigmaY: 9);

  @override
  Widget build(BuildContext context) {
    final contrast = MediaQuery.highContrastOf(context);
    final surface = Theme.of(context).colorScheme.surface;
    final overlap = contrast ? 0.0 : 12.0;
    return Stack(
      fit: StackFit.passthrough,
      clipBehavior: Clip.none,
      children: [
        Positioned.fill(
          top: bottom ? -overlap : 0,
          bottom: bottom ? 0 : -overlap,
          child: IgnorePointer(
            child: !bottom || dockShade
                ? (contrast
                      ? ColoredBox(color: surface)
                      : _PanelShade(bottom: bottom))
                : ClipRect(
                    child: BackdropFilter(
                      filter: _blur,
                      enabled: !contrast,
                      child: contrast
                          ? ColoredBox(color: surface)
                          : CustomPaint(painter: _FooterBlur(surface)),
                    ),
                  ),
          ),
        ),
        Listener(behavior: HitTestBehavior.opaque, child: child),
      ],
    );
  }
}

/// Dim the scrolling content without sampling or blurring it.
class _PanelShade extends StatelessWidget {
  const _PanelShade({required this.bottom});
  final bool bottom;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return DecoratedBox(
      key: ValueKey(bottom ? 'dock-shade' : 'header-shade'),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: bottom ? Alignment.topCenter : Alignment.bottomCenter,
          end: bottom ? Alignment.bottomCenter : Alignment.topCenter,
          colors: dark
              ? const [Colors.transparent, Color(0x14000000), Color(0x4D000000)]
              : const [
                  Colors.transparent,
                  Color(0x08000000),
                  Color(0x22000000),
                ],
          stops: const [0, .38, 1],
        ),
      ),
    );
  }
}

class _FooterBlur extends CustomPainter {
  const _FooterBlur(this.surface);
  final Color surface;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final bounds = Offset.zero & size;
    final edge = bounds.topCenter;
    final length = size.height.clamp(0.0, 24.0);
    // Mask the filtered layer itself before it is composited over the original
    // scene. Fading only the tint would leave a hard line in the blur.
    canvas.drawRect(bounds, Paint()..color = surface.withValues(alpha: .30));
    canvas.drawRect(
      bounds,
      Paint()
        ..blendMode = BlendMode.dstIn
        ..shader = ui.Gradient.linear(
          edge,
          edge.translate(0, length),
          const [
            Color(0x00000000),
            Color(0x18000000),
            Color(0x80000000),
            Color(0xe7000000),
            Color(0xff000000),
          ],
          const [0, .25, .5, .75, 1],
        ),
    );
  }

  @override
  bool shouldRepaint(_FooterBlur old) => surface != old.surface;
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
  const _PanelScrollScope({required this.child, required this.hasHeader});
  final bool hasHeader;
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
    // Fade the moving rows before they cross the title. Keep the wallpaper,
    // toolbar and tap targets outside the mask.
    final edge = widget.hasHeader ? controller.insets.top : -12.0;
    return PrimaryScrollController(
      controller: controller,
      child: ShaderMask(
        blendMode: BlendMode.dstIn,
        shaderCallback: (bounds) => ui.Gradient.linear(
          Offset(0, edge),
          Offset(0, edge + 12),
          const [Colors.transparent, Colors.black],
        ),
        child: widget.child,
      ),
    );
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
