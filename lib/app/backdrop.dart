import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:svoido/app/design.dart';
import 'package:svoido/features/settings/appearance_store.dart';
import 'package:svoido/features/settings/photo_store.dart';
import 'package:svoido/features/settings/wall_settings.dart';

class DayBackdrop extends ConsumerWidget {
  const DayBackdrop({required this.child, this.listId, super.key});
  final Widget child;
  final String? listId;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(appearanceProvider(listId));
    final style = (settings.asData?.value ?? const AppearanceStyle()).forLight(
      Theme.of(context).brightness == Brightness.light,
    );
    return Wallpaper(
      style: style,
      loading: settings.isLoading && !settings.hasValue,
      child: child,
    );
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
        ref
            .watch(appearanceProvider(listId))
            .asData
            ?.value
            .forLight(Theme.of(context).brightness == Brightness.light) ??
        const AppearanceStyle();
    final colors = Theme.of(context).colorScheme;
    return Material(
      color: colors.surface.withValues(alpha: style.opacity / 100),
      shape: RoundedRectangleBorder(
        borderRadius:
            borderRadius ?? const BorderRadius.all(SvoiDoDesign.cardCorner),
        side: BorderSide(color: colors.outlineVariant.withValues(alpha: .64)),
      ),
      clipBehavior: Clip.antiAlias,
      child: child,
    );
  }
}

class Wallpaper extends ConsumerWidget {
  const Wallpaper({
    required this.style,
    this.compact = false,
    this.loading = false,
    this.child,
    this.photo,
    super.key,
  });
  final AppearanceStyle style;
  final bool compact, loading;
  final Widget? child;
  final Uint8List? photo;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final wall = style.wall;
    final tint = style.rgb == null
        ? SvoiDoDesign.accents[style.accent]
        : SvoiDoDesign.rgbColour(style.rgb!);
    final fallback = CustomPaint(
      painter: _WallpaperPainter(
        style.motif,
        tint,
        dark,
        compact,
        style.accent == 0 && style.rgb == null,
      ),
    );
    final placeholder = ColoredBox(
      color: Theme.of(context).scaffoldBackgroundColor,
    );
    Widget background = loading ? placeholder : fallback;
    if (wall.kind == WallKind.gradient || wall.kind == WallKind.solid) {
      final a = wall.angle * math.pi / 180;
      final axis = Alignment(math.cos(a), math.sin(a));
      background = DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: -axis,
            end: axis,
            colors: [
              SvoiDoDesign.rgbColour(wall.first),
              SvoiDoDesign.rgbColour(
                wall.kind == WallKind.solid ? wall.first : wall.second,
              ),
            ],
          ),
        ),
      );
    } else if (wall.kind == WallKind.photo && wall.image != null) {
      final source = photo == null
          ? ref.watch(photoProvider(wall.image!))
          : null;
      final bytes = photo ?? source?.asData?.value;
      if (source?.isLoading == true && bytes == null) {
        background = placeholder;
      }
      if (bytes != null) {
        final alignment = Alignment(wall.x / 100, wall.y / 100);
        final sigma = wall.blur.toDouble();
        final light = wall.brightness / 100;
        Widget image = Image.memory(
          bytes,
          fit: BoxFit.cover,
          alignment: alignment,
          excludeFromSemantics: true,
          errorBuilder: (_, _, _) => fallback,
        );
        if (wall.brightness != 100) {
          image = ColorFiltered(
            colorFilter: ColorFilter.matrix([
              light,
              0,
              0,
              0,
              0,
              0,
              light,
              0,
              0,
              0,
              0,
              0,
              light,
              0,
              0,
              0,
              0,
              0,
              1,
              0,
            ]),
            child: image,
          );
        }
        if (sigma > 0) {
          image = ImageFiltered(
            imageFilter: ui.ImageFilter.blur(
              sigmaX: sigma,
              sigmaY: sigma,
              tileMode: ui.TileMode.clamp,
            ),
            child: image,
          );
        }
        if (wall.zoom != 100) {
          image = Transform.scale(
            scale: wall.zoom / 100,
            alignment: alignment,
            child: image,
          );
        }
        background = wall.zoom != 100 || sigma > 0
            ? ClipRect(child: image)
            : image;
      }
    }
    final custom = background != fallback && background != placeholder;
    return RepaintBoundary(
      child: Stack(
        fit: StackFit.passthrough,
        children: [
          Positioned.fill(child: background),
          if (custom && wall.shade > 0)
            Positioned.fill(
              child: ColoredBox(
                color: Colors.black.withValues(alpha: wall.shade / 100),
              ),
            ),
          if (child != null && (custom || style.motif == 3))
            Positioned.fill(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      (dark ? Colors.black : Colors.white).withValues(
                        alpha: dark ? .68 : .82,
                      ),
                      (dark ? Colors.black : Colors.white).withValues(
                        alpha: dark ? .42 : .58,
                      ),
                      (dark ? Colors.black : Colors.white).withValues(
                        alpha: dark ? .32 : .46,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          if (child != null)
            KeyedSubtree(key: const ValueKey('content'), child: child!)
          else
            const SizedBox.expand(),
        ],
      ),
    );
  }
}

class _WallpaperPainter extends CustomPainter {
  const _WallpaperPainter(
    this.pattern,
    this.tint,
    this.dark,
    this.compact,
    this.original,
  );
  final int pattern;
  final Color tint;
  final bool dark, compact, original;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final rect = Offset.zero & size;

    final base = [
      const Color(0xff294e81),
      const Color(0xff614b90),
      const Color(0xff30507b),
      const Color(0xff876896),
      const Color(0xff394673),
      const Color(0xff3d3b5d),
      const Color(0xff146863),
      const Color(0xff3b5994),
      const Color(0xff31789b),
      const Color(0xff884b9e),
      const Color(0xff3e408a),
      const Color(0xff357e6f),
    ][pattern];
    final hue = Color.lerp(base, tint, original ? 0 : .35)!;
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
    if (pattern == 6) {
      for (var layer = 0; layer < 3; layer++) {
        final unit = size.shortestSide / 6;
        final colour = Color.lerp(
          hue,
          dark ? const Color(0xff061d2a) : Colors.white,
          .24 * layer,
        )!;
        final trees = Paint()
          ..color = colour.withValues(alpha: dark ? .65 : .42);
        for (int i = -1; i <= 8; i++) {
          final x = (i + .33 * layer) * unit;
          final y =
              size.height * (.37 + .18 * layer) +
              math.sin(i * 7.7 + layer) * unit * .53;
          final path = Path()..moveTo(x, y);
          for (int k = 1; k <= 4; k++) {
            path.lineTo(x + unit * .19 * k, y + unit * .53 * k);
            path.lineTo(x + unit * .075 * k, y + unit * .53 * k);
          }
          path.lineTo(x + unit * .11, size.height);
          path.lineTo(x - unit * .11, size.height);
          for (int k = 4; k >= 1; k--) {
            path.lineTo(x - unit * .075 * k, y + unit * .53 * k);
            path.lineTo(x - unit * .19 * k, y + unit * .53 * k);
          }
          canvas.drawPath(path..close(), trees);
        }
      }
    } else if (pattern == 8 || pattern == 9) {
      final unit = compact ? size.shortestSide / 120 : 1.0;
      final pen = Paint()
        ..color = (dark ? Colors.white : hue).withValues(
          alpha: dark ? .18 : .28,
        )
        ..style = PaintingStyle.stroke
        ..strokeWidth = unit;
      if (pattern == 8) {
        for (var y = 0.0; y < size.height + 30 * unit; y += 15 * unit) {
          final path = Path()..moveTo(0, y);
          for (var x = 0.0; x < size.width; x += 136 * unit) {
            path.cubicTo(
              x + 40 * unit,
              y - 42 * unit,
              x + 96 * unit,
              y + 42 * unit,
              x + 136 * unit,
              y,
            );
          }
          canvas.drawPath(path, pen);
        }
      } else {
        for (var row = 0; row * 20 * unit < size.height; row++) {
          for (
            var x = (row.isOdd ? 10.0 : 0.0) * unit;
            x < size.width;
            x += 20 * unit
          ) {
            canvas.drawCircle(
              Offset(x, row * 20 * unit),
              unit * (1.6 + math.sin(x / unit / 50 + row / 3)),
              pen..style = PaintingStyle.fill,
            );
          }
        }
      }
    } else if (pattern == 3) {
      _mountains(canvas, size, hue);
    } else {
      final unit = compact
          ? size.shortestSide / (size.shortestSide < 120 ? 208 : 166)
          : 1.0;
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
            case 10:
              const stars = [
                Offset(-36, 8),
                Offset(-22, -17),
                Offset(3, -9),
                Offset(7, 15),
                Offset(28, 27),
                Offset(38, -6),
              ];
              canvas.drawPath(Path()..addPolygon(stars, false), ink);
              for (final star in stars) {
                canvas.drawCircle(star, 2.4, ink..style = PaintingStyle.fill);
              }
              ink.style = PaintingStyle.stroke;
            case 11:
              canvas.drawRRect(
                RRect.fromRectAndRadius(
                  const Rect.fromLTWH(-18, -18, 36, 36),
                  const Radius.circular(9),
                ),
                ink,
              );
              canvas.drawPath(
                Path()
                  ..moveTo(-9, 0)
                  ..lineTo(-2, 7)
                  ..lineTo(11, -7),
                ink,
              );
              canvas.drawCircle(const Offset(30, -23), 2, ink);
            case 7:
              final cube = Path()
                ..moveTo(0, -24)
                ..lineTo(21, -12)
                ..lineTo(21, 12)
                ..lineTo(0, 24)
                ..lineTo(-21, 12)
                ..lineTo(-21, -12)
                ..close()
                ..moveTo(-21, -12)
                ..lineTo(0, 0)
                ..lineTo(21, -12)
                ..moveTo(0, 0)
                ..lineTo(0, 24);
              canvas.drawPath(cube, ink);
              canvas.translate(32, 26);
              canvas.scale(.4);
              canvas.drawPath(cube, ink..strokeWidth = 2);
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
    final frame = Offset.zero & size;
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

    // Keep the peaks proportional in tall windows and extend the foreground.
    final height = math.min(size.height, size.width * .92);
    canvas.translate(0, (size.height - height) * .46);
    canvas.scale(size.width, height);
    final bottom = size.height / height;
    void ridge(List<Offset> skyline, Color color) {
      final polygon = Path()
        ..addPolygon(skyline, false)
        ..lineTo(1, bottom)
        ..lineTo(0, bottom)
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
      tint != old.tint ||
      original != old.original ||
      dark != old.dark ||
      compact != old.compact;
}
