import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:svoido/app/design.dart';
import 'package:svoido/features/settings/appearance_store.dart';

class DayBackdrop extends ConsumerWidget {
  const DayBackdrop({required this.child, this.listId, super.key});
  final Widget child;
  final String? listId;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final style =
        ref.watch(appearanceProvider(listId)).asData?.value ??
        const AppearanceStyle();
    return Wallpaper(style: style, child: child);
  }
}

class TaskCardSurface extends ConsumerWidget {
  const TaskCardSurface({
    required this.child,
    this.listId,
    this.borderRadius,
    super.key,
  });
  final Widget child;
  final String? listId;
  final BorderRadius? borderRadius;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final style =
        ref.watch(appearanceProvider(listId)).asData?.value ??
        const AppearanceStyle();
    final colors = Theme.of(context).colorScheme;
    return Material(
      color: colors.surface.withValues(alpha: style.opacity / 100),
      shape: RoundedRectangleBorder(
        borderRadius: borderRadius ?? BorderRadius.circular(16),
        side: BorderSide(color: colors.outlineVariant.withValues(alpha: .64)),
      ),
      clipBehavior: Clip.antiAlias,
      child: child,
    );
  }
}

class Wallpaper extends StatelessWidget {
  const Wallpaper({
    required this.style,
    this.compact = false,
    this.child,
    super.key,
  });
  final AppearanceStyle style;
  final bool compact;
  final Widget? child;

  @override
  Widget build(BuildContext context) => RepaintBoundary(
    child: CustomPaint(
      painter: _WallpaperPainter(
        style.pattern,
        style.accent,
        Theme.of(context).brightness == Brightness.dark,
        compact,
      ),
      child: child,
    ),
  );
}

class _WallpaperPainter extends CustomPainter {
  const _WallpaperPainter(this.pattern, this.accent, this.dark, this.compact);
  final int pattern, accent;
  final bool dark, compact;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final rect = Offset.zero & size;
    final tint = SvoiDoDesign.accents[accent];
    final base = [
      const Color(0xff294e81),
      const Color(0xff614b90),
      const Color(0xff30507b),
      const Color(0xff876896),
      const Color(0xff394673),
      const Color(0xff3d3b5d),
    ][pattern];
    final hue = Color.lerp(base, tint, accent == 0 ? 0 : .35)!;
    if (pattern == 5) {
      final solid = dark
          ? Color.lerp(const Color(0xff14131e), hue, .15)!
          : Color.lerp(Colors.white, hue, .08)!;
      canvas.drawRect(rect, Paint()..color = solid);
      return;
    }
    final paint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: dark
            ? [
                Color.lerp(const Color(0xff121e38), hue, .40)!,
                Color.lerp(const Color(0xff071226), hue, .12)!,
                Color.lerp(const Color(0xff11213b), hue, .30)!,
              ]
            : [
                Color.lerp(Colors.white, hue, .13)!,
                Color.lerp(Colors.white, hue, .055)!,
                Color.lerp(Colors.white, hue, .19)!,
              ],
      ).createShader(rect);
    canvas.drawRect(rect, paint);

    canvas.save();
    canvas.clipRect(rect);
    if (pattern == 3) {
      _mountains(canvas, size, hue);
    } else {
      final unit = compact ? size.shortestSide / 118 : 1.0;
      canvas.scale(unit, unit);
      final w = size.width / unit, h = size.height / unit;
      final ink = Paint()
        ..color = (dark ? Color.lerp(hue, const Color(0xff92c7ff), .52)! : hue)
            .withValues(alpha: dark ? .40 : .32)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.1;
      for (int row = -1; row * 105 < h + 75; row++) {
        for (int col = -1; col * 113 < w + 80; col++) {
          final hash = ((row + 3) * 157 + (col + 7) * 83).abs();
          canvas.save();
          canvas.translate(
            col * 113.0 +
                (row.isEven ? 17 : 58) +
                10 * math.sin(hash.toDouble()),
            row * 105.0 + 34 + 14 * math.cos(hash.toDouble()),
          );
          canvas.rotate((hash % 23 - 11) * .14);
          final scale = .68 + (hash % 7) * .14;
          canvas.scale(scale, scale);
          switch (pattern) {
            case 0:
              final outline = Path()
                ..moveTo(-24, 17)
                ..cubicTo(-24, -4, -1, -18, 28, -19)
                ..cubicTo(19, 5, 4, 22, -24, 17)
                ..close();
              final veins = Path()
                ..moveTo(-29, 21)
                ..quadraticBezierTo(-3, 6, 27, -19)
                ..moveTo(-15, 12)
                ..lineTo(-12, -2)
                ..moveTo(-4, 6)
                ..lineTo(0, -10)
                ..moveTo(6, -2)
                ..lineTo(12, -15)
                ..moveTo(-11, 10)
                ..lineTo(2, 11)
                ..moveTo(2, 1)
                ..lineTo(14, 2);
              canvas.drawPath(outline, ink);
              canvas.drawPath(veins, ink);
            case 1:
              canvas.drawPath(
                Path()
                  ..moveTo(0, -12)
                  ..quadraticBezierTo(1, -2, 8, 0)
                  ..quadraticBezierTo(1, 2, 0, 13)
                  ..quadraticBezierTo(-2, 2, -9, 0)
                  ..quadraticBezierTo(-2, -2, 0, -12)
                  ..close(),
                ink,
              );
              canvas.drawCircle(const Offset(23, 18), 1.4, ink);
            case 2:
              for (var i = 0; i < 4; i++) {
                final a = i * 7.0;
                canvas.drawPath(
                  Path()
                    ..moveTo(-52, -22 + a)
                    ..cubicTo(-20, -48 + a, 9, 38 + a, 54, 10 + a),
                  ink,
                );
              }
            case 4:
              canvas.drawCircle(Offset.zero, 10, ink);
              canvas.rotate(-.30);
              canvas.drawOval(
                Rect.fromCenter(center: Offset.zero, width: 42, height: 7),
                ink,
              );
              canvas.drawCircle(const Offset(28, 19), 1.2, ink);
          }
          canvas.restore();
        }
      }
    }
    canvas.restore();
  }

  void _mountains(Canvas canvas, Size size, Color hue) {
    canvas.scale(size.width, size.height);
    const frame = Rect.fromLTWH(0, 0, 1, 1);
    final twilight = dark
        ? const [Color(0xff263c67), Color(0xff9a718f), Color(0xffe6a396)]
        : const [Color(0xfff3e7ed), Color(0xffffd6bd), Color(0xffebc3cf)];
    canvas.drawRect(
      frame,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: twilight,
        ).createShader(frame),
    );

    void ridge(List<Offset> skyline, Color color) {
      final polygon = Path()
        ..addPolygon(skyline, false)
        ..lineTo(1, 1)
        ..lineTo(0, 1)
        ..close();
      canvas.drawPath(polygon, Paint()..color = Color.lerp(color, hue, .15)!);
    }

    ridge(const [
      Offset(0, .66),
      Offset(.11, .58),
      Offset(.22, .62),
      Offset(.36, .42),
      Offset(.42, .47),
      Offset(.53, .37),
      Offset(.61, .42),
      Offset(.77, .18),
      Offset(.82, .31),
      Offset(.91, .39),
      Offset(1, .34),
    ], dark ? const Color(0xffa07a97) : const Color(0xffc099b8));
    final face = Path()
      ..moveTo(.77, .18)
      ..lineTo(.73, .38)
      ..lineTo(.78, .32)
      ..lineTo(.90, .55)
      ..lineTo(.96, .43)
      ..lineTo(.82, .31)
      ..close();
    canvas.drawPath(
      face,
      Paint()..color = dark ? const Color(0xffc793a3) : const Color(0xffe8c1ca),
    );
    ridge(const [
      Offset(0, .69),
      Offset(.09, .64),
      Offset(.2, .72),
      Offset(.38, .60),
      Offset(.48, .53),
      Offset(.59, .62),
      Offset(.70, .56),
      Offset(.81, .43),
      Offset(.94, .58),
      Offset(1, .53),
    ], dark ? const Color(0xff625d8b) : const Color(0xffb7a4bd));
    ridge(const [
      Offset(0, .88),
      Offset(.13, .78),
      Offset(.27, .81),
      Offset(.43, .75),
      Offset(.55, .78),
      Offset(.72, .67),
      Offset(.79, .69),
      Offset(.93, .57),
      Offset(1, .59),
    ], dark ? const Color(0xff353b66) : const Color(0xff8e89aa));
  }

  @override
  bool shouldRepaint(_WallpaperPainter old) =>
      pattern != old.pattern ||
      accent != old.accent ||
      dark != old.dark ||
      compact != old.compact;
}
