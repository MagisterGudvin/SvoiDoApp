import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';

/// The indices are persisted by AppearanceStore. Slot 5 is the plain theme.
class LandscapePainter extends CustomPainter {
  const LandscapePainter(this.id, this.dark, this.tint);
  final int id;
  final bool dark;
  final Color? tint;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    canvas.save();
    canvas.clipRect(Offset.zero & size);
    final unit = size.width / 400;
    canvas.scale(unit);
    final height = size.height / unit;
    // Keep the horizon, sun and silhouettes visible in landscape thumbnails.
    canvas.translate(0, height * .61);
    final aspect = math.min(1.0, height / 300);
    canvas.scale(1, aspect);
    _Scene(canvas, id, dark, tint, aspect).draw();
    canvas.restore();
  }

  @override
  bool shouldRepaint(LandscapePainter old) =>
      id != old.id || dark != old.dark || tint != old.tint;
}

// Sky, horizon, light, distant hills, middle ground, foreground, ink.
const _palettes = [
  [0x62caca, 0xffefb6, 0xfffbde, 0x8dbd82, 0x489570, 0x21665a, 0x113e48],
  [0x221849, 0xed9ec2, 0xffecbc, 0xa266a6, 0x524891, 0x343067, 0x17193c],
  [0xee7594, 0xffd28c, 0xfff7ae, 0xe58170, 0xb44569, 0x722957, 0x341c47],
  [0x528ded, 0xffd0b4, 0xfff9ee, 0x9fa6dc, 0x506ec1, 0x24428d, 0x112956],
  [0x181b4e, 0x9970df, 0xffce99, 0x8054c1, 0x493d91, 0x292465, 0x111535],
  [0xf3f5fc, 0xf3f5fc, 0, 0, 0, 0, 0],
  [0x4a94a1, 0xf2e7be, 0xfff4ce, 0x89b5ae, 0x4c9087, 0x226468, 0x11384a],
  [0x5f9ec6, 0xffdeb0, 0xfff9d8, 0xe8ae78, 0xd27c55, 0xab483e, 0x682d36],
  [0x4cacf0, 0xffe3ba, 0xfffdea, 0x71ccce, 0x238fae, 0x235391, 0x142d60],
  [0xf899ad, 0xffe3ca, 0xfffbda, 0xe697af, 0xb0619a, 0x774981, 0x412957],
  [0x102354, 0x3ddabf, 0xd8fff1, 0x3584a3, 0x245194, 0x132f64, 0x091633],
  [0x77bde6, 0xffedc8, 0xfffdec, 0xc6ba96, 0x94ac69, 0x588051, 0x244944],
];

class _Scene {
  _Scene(this.c, this.id, this.dark, this.tint, this.aspect);
  final double aspect;
  final Canvas c;
  final int id;
  final bool dark;
  final Color? tint;
  final brush = Paint();
  late final colors = [
    for (final v in _palettes[id])
      Color.lerp(Color(0xff000000 | v), tint, tint == null ? 0 : .12)!,
  ];
  Color ink(int n) => colors[n];
  void fill(Path path, int n) => c.drawPath(path, brush..color = ink(n));
  void disk(double x, double y, double r, int n) =>
      c.drawCircle(Offset(x, y), r, brush..color = ink(n));
  void shape(int n, List<double> points) {
    final p = Path()..moveTo(points[0], points[1]);
    for (int i = 2; i < points.length; i += 2) {
      p.lineTo(points[i], points[i + 1]);
    }
    fill(p..close(), n);
  }

  void ground(Path p, int n) => fill(
    p
      ..lineTo(400, 3000)
      ..lineTo(0, 3000)
      ..close(),
    n,
  );
  void hill(int n, double y, double a, double b, double end) {
    ground(
      Path()
        ..moveTo(0, y)
        ..cubicTo(136, a, 234, b, 400, end),
      n,
    );
  }

  void pine(double x, double y, double h, int n) {
    c.save();
    c.translate(x, y);
    c.scale(h / 100);
    shape(n, [
      0,
      -100,
      -10,
      -69,
      -5,
      -71,
      -16,
      -47,
      -9,
      -50,
      -22,
      -24,
      -12,
      -28,
      -27,
      -5,
      -3,
      -11,
      -3,
      2,
      3,
      2,
      3,
      -11,
      27,
      -5,
      12,
      -28,
      22,
      -24,
      9,
      -50,
      16,
      -47,
      5,
      -71,
      10,
      -69,
    ]);
    c.restore();
  }

  void wood(int n, double y, double slope, double h) {
    final p = Path()..moveTo(0, y);
    for (var i = 0; i <= 32; i++) {
      final t = i / 32;
      final base = y + slope * t + 13 * math.sin(6 * t);
      p.lineTo(t * 400, base);
      pine(t * 400, base + 22, h * (.58 + (i * 17 % 23) / 30), n);
    }
    ground(p, n);
  }

  void birds(double x, double y) {
    for (int i = 0; i < 3; i++) {
      final dx = x + 23 * i, dy = y + (i == 1 ? -13 : 5) * 1.0;
      fill(
        Path()
          ..moveTo(dx - 10, dy - 4)
          ..quadraticBezierTo(dx - 3, dy - 4, dx, dy)
          ..quadraticBezierTo(dx + 4, dy - 6, dx + 12, dy - 6)
          ..quadraticBezierTo(dx + 4, dy - 3, dx, dy + 4)
          ..close(),
        6,
      );
    }
  }

  void sea(int n, double x) {
    c.drawRect(
      const Rect.fromLTWH(0, 0, 400, 3000),
      Paint()
        ..shader = ui.Gradient.linear(
          const Offset(0, 0),
          const Offset(0, 175),
          [ink(n), ink(5)],
        ),
    );
    for (int i = 0; i < 17; i++) {
      final dx = x + math.cos(i * 5) * 18, y = 6 + i * 5.5;
      final w = (17 - i) * 1.9 + 6;
      c.drawOval(
        Rect.fromLTRB(dx - w, y, dx + w, y + 2.4),
        brush..color = ink(2).withValues(alpha: .83 - i * .038),
      );
    }
  }

  void peaks() {
    shape(3, [
      0,
      2,
      0,
      -83,
      58,
      -47,
      119,
      -111,
      177,
      -59,
      294,
      -164,
      335,
      -102,
      367,
      -87,
      400,
      -112,
      400,
      5,
    ]);
    shape(4, [
      0,
      10,
      0,
      -36,
      57,
      -16,
      119,
      -111,
      107,
      -63,
      133,
      -77,
      154,
      -40,
      198,
      -80,
      211,
      -74,
      294,
      -164,
      274,
      -85,
      306,
      -104,
      364,
      -28,
      400,
      -43,
      400,
      16,
    ]);
    shape(2, [
      187,
      -68,
      294,
      -164,
      335,
      -102,
      367,
      -87,
      326,
      -93,
      293,
      -140,
      264,
      -84,
      266,
      -114,
      236,
      -85,
      240,
      -99,
    ]);
    shape(2, [67, -56, 119, -111, 177, -59, 124, -88, 101, -57, 107, -83]);
    hill(5, -64, 29, -10, -53);
  }

  void flowers() {
    for (int i = 0; i < 36; i++) {
      final x = (i * 157 % 409).toDouble(), y = 57.0 + (i * 41 % 89);
      final r = 4.0 + (i % 6);
      fill(
        Path()
          ..moveTo(x - 2, y + 70)
          ..quadraticBezierTo(x + 14, y + 26, x, y)
          ..quadraticBezierTo(x + 18, y + 28, x + 2, y + 70),
        6,
      );
      for (int j = 0; j < 5; j++) {
        disk(
          x + r * math.cos(j * 1.257),
          y + r * math.sin(j * 1.257),
          r * .78,
          i.isEven ? 2 : 3,
        );
      }
      disk(x, y, r * .6, 1);
    }
  }

  void draw() {
    if (id == 5) {
      c.drawColor(dark ? const Color(0xff171c26) : ink(0), BlendMode.srcOver);
      return;
    }
    final night = id == 1 || id == 4 || id == 10;
    final top = dark
        ? Color.lerp(ink(0), const Color(0xff081438), .72)!
        : ink(0);
    c.drawPaint(
      Paint()
        ..shader = ui.Gradient.linear(
          const Offset(0, -280),
          const Offset(0, 15),
          [top, ink(1)],
        ),
    );
    if (night || dark) {
      for (int i = 0; i < 68; i++) {
        c.drawCircle(
          Offset((i * 167 % 400).toDouble(), -76.0 - (i * i * 13 % 390)),
          i % 5 == 0 ? 1.6 : .85,
          brush..color = const Color(0xccffffff),
        );
      }
    }
    if (id == 10) {
      for (int i = 0; i < 3; i++) {
        final y = -196.0 + i * 36;
        c.drawPath(
          Path()
            ..moveTo(0, y)
            ..cubicTo(192, y + 210, 208, y - 120, 400, y + 30)
            ..lineTo(400, -440)
            ..lineTo(0, -440),
          Paint()
            ..shader = ui.Gradient.linear(
              Offset(0, y - 72),
              Offset(0, y + 55),
              [
                const Color(0x0049ffcd),
                i == 0 ? const Color(0x998679ff) : const Color(0x9957ffbd),
              ],
            ),
        );
      }
    } else if (id == 4) {
      c.save();
      c.translate(260, 0);
      c.scale(aspect, 1);
      c.translate(-260, 0);
      disk(260, -103, 71, 2);
      c.save();
      c.translate(260, -103);
      c.rotate(-.32);
      fill(
        Path()
          ..moveTo(-126, 0)
          ..quadraticBezierTo(-126, -14, -68, -17)
          ..quadraticBezierTo(-163, 5, 0, 5)
          ..quadraticBezierTo(163, 5, 68, -17)
          ..quadraticBezierTo(126, -14, 126, 0)
          ..cubicTo(126, 32, -126, 32, -126, 0),
        3,
      );
      c.restore();
      c.restore();
    } else if (id == 1) {
      c.save();
      c.translate(249, 0);
      c.scale(aspect, 1);
      c.translate(-249, 0);
      fill(
        Path()
          ..moveTo(249, -154)
          ..cubicTo(161, -124, 251, -19, 294, -103)
          ..cubicTo(250, -76, 220, -117, 249, -154),
        2,
      );
      c.restore();
    } else {
      c.save();
      c.translate(id == 3 || id == 8 ? 106 : 270, 0);
      c.scale(aspect, 1);
      disk(0, id == 2 ? -36 : -106, id == 2 ? 63 : 42, 2);
      c.restore();
      birds(id == 3 || id == 8 ? 216 : 68, -105);
    }
    switch (id) {
      case 0:
        hill(3, -80, -100, 96, -64);
        hill(4, 24, -92, -86, 72);
        hill(5, 44, 135, -31, 12);
        hill(6, 28, 37, 212, 80);
        flowers();
      case 1:
        hill(3, -50, -82, 50, -52);
        sea(4, 245);
        hill(5, -42, 87, 100, -24);
        pine(65, 56, 178, 6);
        pine(122, 80, 108, 6);
        hill(6, 18, 86, 168, 54);
      case 2:
        sea(3, 270);
        hill(5, -38, -13, 105, 34);
        hill(6, 39, 167, 93, -7);
      case 3:
        peaks();
        wood(6, 68, -42, 44);
        pine(344, 68, 144, 6);
        pine(391, 84, 192, 6);
      case 4:
        hill(4, -15, -112, 133, -65);
        hill(5, 54, 85, -86, -14);
        hill(6, 5, 17, 183, 65);
      case 6:
        hill(3, -69, 23, -68, -32);
        wood(4, 28, -60, 40);
        wood(5, -36, 136, 72);
        wood(6, 144, -84, 96);
        pine(49, 150, 267, 6);
        pine(350, 120, 225, 6);
      case 7:
        hill(3, -43, -99, 93, -34);
        hill(4, 51, 69, -94, -41);
        hill(5, -26, -69, 115, 32);
        hill(6, 132, 103, 0, 85);
      case 8:
        sea(3, 106);
        shape(2, [252, -3, 266, -97, 292, -97, 305, 0]);
        shape(5, [260, -52, 264, -75, 295, -75, 299, -52]);
        shape(6, [
          258,
          -96,
          258,
          -103,
          264,
          -103,
          264,
          -122,
          256,
          -122,
          279,
          -140,
          302,
          -122,
          294,
          -122,
          294,
          -103,
          301,
          -103,
          301,
          -96,
        ]);
        shape(2, [270, -120, 288, -120, 288, -105, 270, -105]);
        hill(5, 115, 44, 10, -28);
        hill(6, 72, 144, 11, 44);
      case 9:
        hill(3, -37, -100, 69, -49);
        hill(4, 57, 2, -88, -8);
        hill(5, -12, 2, 85, 65);
        hill(6, 138, 122, 17, 24);
        flowers();
      case 10:
        peaks();
        sea(4, 184);
        hill(6, 19, 145, 131, -18);
      case 11:
        hill(3, -51, -71, 53, -18);
        hill(4, 57, -55, -22, -68);
        for (int i = 0; i < 7; i++) {
          final x = 210.0 + i * 25, y = -9.0 - i * 5;
          c.drawOval(
            Rect.fromLTRB(x - 9, y - 42 - i * 5, x + 9, y + 8),
            brush..color = ink(6),
          );
        }
        hill(5, -7, -75, 108, 18);
        hill(6, 96, 125, -5, -10);
        fill(
          Path()
            ..moveTo(158, -4)
            ..cubicTo(441, 64, 2, 89, 136, 210)
            ..lineTo(270, 210)
            ..cubicTo(28, 99, 481, 53, 158, -4),
          1,
        );
    }
  }
}
