import "dart:ui" show SemanticsRole;

import 'package:material_ui/material_ui.dart';
import 'package:svoido/app/design.dart';

Future<String?> showTabMenu(
  BuildContext context,
  Rect tab,
  List<PopupMenuItem<String>> items,
) {
  final theme = Theme.of(context);
  final labels = MaterialLocalizations.of(context);
  final reduced = MediaQuery.disableAnimationsOf(context);
  return showGeneralDialog<String>(
    context: context,
    useRootNavigator: false,
    barrierDismissible: true,
    barrierLabel: labels.modalBarrierDismissLabel,
    // Keep the native dismiss barrier. Paint the dimming inside the route
    // so the pressed label stays visible and both fade out together.
    barrierColor: Colors.transparent,
    transitionDuration: reduced ? Duration.zero : SvoiDoDesign.menuDuration,
    transitionBuilder: (_, animation, _, child) => FadeTransition(
      opacity: animation.drive(CurveTween(curve: SvoiDoDesign.easing)),
      child: child,
    ),
    pageBuilder: (context, _, _) => Theme(
      data: theme,
      child: Stack(
        children: [
          Positioned.fill(
            child: IgnorePointer(
              child: CustomPaint(
                key: const ValueKey('tab-menu-dim'),
                painter: _DimBehindTab(
                  tab,
                  theme.colorScheme.scrim.withValues(
                    alpha: theme.brightness == Brightness.dark ? 0.54 : 0.38,
                  ),
                ),
              ),
            ),
          ),
          Positioned.fill(
            child: CustomSingleChildLayout(
              delegate: _MenuPosition(tab, MediaQuery.paddingOf(context)),
              child: Semantics(
                role: SemanticsRole.menu,
                scopesRoute: true,
                namesRoute: true,
                explicitChildNodes: true,
                label: labels.popupMenuLabel,
                child: Material(
                  key: const ValueKey('tab-menu-panel'),
                  color: theme.colorScheme.surfaceContainerHigh,
                  borderRadius: SvoiDoDesign.controlRadius,
                  clipBehavior: Clip.antiAlias,
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.symmetric(vertical: 6),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: items,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    ),
  );
}

class _DimBehindTab extends CustomPainter {
  const _DimBehindTab(this.tab, this.color);
  final Rect tab;
  final Color color;
  @override
  void paint(Canvas canvas, Size size) {
    final focus = Rect.fromCenter(
      center: tab.center,
      width: tab.width + 16,
      height: tab.height - 8,
    );
    canvas.drawPath(
      Path()
        ..fillType = PathFillType.evenOdd
        ..addRect(Offset.zero & size)
        ..addRRect(RRect.fromRectAndRadius(focus, const Radius.circular(24))),
      Paint()..color = color,
    );
  }

  @override
  bool shouldRepaint(_DimBehindTab old) => old.tab != tab || old.color != color;
}

class _MenuPosition extends SingleChildLayoutDelegate {
  const _MenuPosition(this.tab, this.insets);
  final Rect tab;
  final EdgeInsets insets;
  @override
  BoxConstraints getConstraintsForChild(BoxConstraints constraints) {
    final width = (constraints.maxWidth - insets.horizontal - 20).clamp(
      0.0,
      264.0,
    );
    return BoxConstraints(
      minWidth: width,
      maxWidth: width,
      maxHeight: (constraints.maxHeight - insets.vertical - 20).clamp(
        0.0,
        double.infinity,
      ),
    );
  }

  @override
  Offset getPositionForChild(Size size, Size childSize) {
    final bounds = (insets + const EdgeInsets.all(10)).deflateRect(
      Offset.zero & size,
    );
    final x = tab.center.dx < size.width / 2
        ? tab.left
        : tab.right - childSize.width;
    return Offset(
      x.clamp(bounds.left, bounds.right - childSize.width),
      (tab.bottom + 4).clamp(bounds.top, bounds.bottom - childSize.height),
    );
  }

  @override
  bool shouldRelayout(_MenuPosition old) =>
      old.tab != tab || old.insets != insets;
}
