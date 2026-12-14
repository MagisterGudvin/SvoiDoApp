import 'package:material_ui/material_ui.dart';
import 'package:svoido/features/profile/profile.dart';
import 'package:svoido/features/tasks/task.dart';
import 'package:svoido/l10n/strings.dart';

extension SvoiDoStrings on BuildContext {
  Strings get words => Strings.of(this)!;
}

class SvoiDoDesign {
  static const tapSize = 48.0;
  static const gutter = 12.0;
  static const controlRadius = BorderRadius.all(Radius.circular(14));
  static const cardCorner = Radius.circular(16);
  static const panelCorner = Radius.circular(22);
  static const motion = Duration(milliseconds: 180);
  static const easing = Curves.easeOutCubic;
  static const menuDuration = Duration(milliseconds: 150);
  static const microDuration = Duration(milliseconds: 100);
  static AnimationStyle menuMotion(BuildContext context) =>
      MediaQuery.disableAnimationsOf(context)
      ? AnimationStyle.noAnimation
      : const AnimationStyle(
          duration: menuDuration,
          reverseDuration: microDuration,
          curve: easing,
          reverseCurve: Curves.easeInCubic,
        );
  static AnimationStyle sheetMotion(BuildContext context) =>
      MediaQuery.disableAnimationsOf(context)
      ? AnimationStyle.noAnimation
      : const AnimationStyle(duration: motion, reverseDuration: motion);

  static const accents = [
    Color(0xffb5a3ff),
    Color(0xff65aaff),
    Color(0xff79d9af),
    Color(0xffffcd6c),
    Color(0xffffa68c),
    Color(0xffe6a0ef),
  ];
  static const lightAccents = [
    Color(0xff5845a6),
    Color(0xff245eaa),
    Color(0xff206a51),
    Color(0xff7c560b),
    Color(0xff983f30),
    Color(0xff843b8e),
  ];
  static Color rgbColour(int rgb) => Color(0xff000000 | rgb);
  static Color readableAccent(int rgb, bool dark) {
    final source = rgbColour(rgb);
    final target = dark ? Colors.white : Colors.black;
    for (var step = 0; step < 100; step++) {
      final candidate = Color.lerp(source, target, step / 100)!;
      final luminance = candidate.computeLuminance();
      if (dark ? luminance >= .40 : luminance <= .12) return candidate;
    }
    return target;
  }

  static ThemeData theme(
    Brightness brightness, {
    bool amoled = false,
    int accent = 0,
    int? rgb,
  }) {
    final dark = brightness == Brightness.dark;
    final primary = rgb != null
        ? readableAccent(rgb, dark)
        : dark
        ? accents[accent]
        : lightAccents[accent];
    final scheme =
        ColorScheme.fromSeed(
          seedColor: primary,
          brightness: brightness,
        ).copyWith(
          primary: primary,
          onPrimary: dark ? const Color(0xff171125) : Colors.white,
          surface: dark
              ? (amoled ? Colors.black : const Color(0xff101119))
              : const Color(0xfff8f7fd),
          surfaceContainer: dark
              ? const Color(0xff1d1e2c)
              : const Color(0xffefedf7),
          surfaceContainerHigh: dark
              ? const Color(0xff262636)
              : const Color(0xffe8e5f1),
          onSurface: dark ? const Color(0xfff5f3fd) : const Color(0xff1d1c28),
          onSurfaceVariant: dark
              ? const Color(0xffc1bed0)
              : const Color(0xff535060),
          outlineVariant: dark
              ? const Color(0xff373647)
              : const Color(0xffd5d1e1),
          tertiary: dark ? const Color(0xff81e0d0) : const Color(0xff176957),
        );
    final border = OutlineInputBorder(
      borderRadius: controlRadius,
      borderSide: BorderSide(color: scheme.outlineVariant),
    );
    const panel = RoundedRectangleBorder(
      borderRadius: BorderRadius.all(cardCorner),
    );
    final notice = Color.alphaBlend(
      primary.withValues(alpha: .07),
      scheme.surfaceContainer,
    );
    return ThemeData(
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: notice,
        contentTextStyle: TextStyle(color: scheme.onSurface, fontSize: 15),
        actionTextColor: primary,
        shape: panel.copyWith(side: BorderSide(color: scheme.outlineVariant)),
        elevation: 0,
        insetPadding: const EdgeInsets.all(gutter),
      ),
      popupMenuTheme: PopupMenuThemeData(
        color: scheme.surfaceContainer,
        shape: panel,
        elevation: 3,
      ),
      iconButtonTheme: IconButtonThemeData(
        style: IconButton.styleFrom(minimumSize: const Size.square(tapSize)),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          minimumSize: const Size(64, tapSize),
          shape: const RoundedRectangleBorder(borderRadius: controlRadius),
        ),
      ),
      colorScheme: scheme,
      scaffoldBackgroundColor: scheme.surface,
      appBarTheme: AppBarTheme(
        backgroundColor: scheme.surface,
        foregroundColor: scheme.onSurface,
        scrolledUnderElevation: 0,
        centerTitle: false,
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: scheme.surfaceContainer,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.all(panelCorner),
        ),
        insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
        constraints: const BoxConstraints(minWidth: 280, maxWidth: 480),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size(64, tapSize),
          shape: const RoundedRectangleBorder(borderRadius: controlRadius),
        ),
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        elevation: 1,
        highlightElevation: 3,
        shape: const CircleBorder(),
        backgroundColor: primary,
        foregroundColor: scheme.onPrimary,
      ),
      bottomSheetTheme: BottomSheetThemeData(
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: panelCorner),
        ),
        backgroundColor: scheme.surfaceContainer,
        showDragHandle: false,
      ),
      inputDecorationTheme: InputDecorationTheme(
        border: border,
        enabledBorder: border,
      ),
      dividerTheme: DividerThemeData(
        color: scheme.outlineVariant,
        thickness: 1,
      ),
    );
  }

  static ThemeMode mode(DisplayTheme? selected) => switch (selected) {
    DisplayTheme.light => ThemeMode.light,
    null || DisplayTheme.dark || DisplayTheme.amoled => ThemeMode.dark,
    DisplayTheme.system => ThemeMode.system,
  };
}

class BrandMark extends StatelessWidget {
  const BrandMark({super.key, this.size = 64});
  final double size;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: SizedBox.square(
      dimension: size,
      child: const CustomPaint(painter: _MarkPainter()),
    ),
  );
}

class _MarkPainter extends CustomPainter {
  const _MarkPainter();
  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 96, size.height / 96);
    const tile = Rect.fromLTWH(0, 0, 96, 96);
    canvas.drawRRect(
      RRect.fromRectAndRadius(tile, const Radius.circular(23)),
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xff2862ff), Color(0xff4468ff)],
        ).createShader(tile),
    );
    final stroke = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = 9
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    canvas.drawPath(
      Path()
        ..moveTo(18, 68)
        ..lineTo(24, 74)
        ..lineTo(35, 62)
        ..lineTo(58, 62)
        ..cubicTo(70, 62, 70, 46, 58, 46)
        ..lineTo(41, 46)
        ..cubicTo(29, 46, 29, 29, 41, 29)
        ..lineTo(68, 29)
        ..lineTo(77, 20),
      stroke,
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(_MarkPainter oldDelegate) => false;
}

String scopeName(Strings s, TaskScope scope) => switch (scope) {
  TaskScope.inbox => s.inbox,
  TaskScope.day => s.day,
  TaskScope.important => s.important,
  TaskScope.planned => s.planned,
  TaskScope.all => s.allTasks,
  TaskScope.done => s.done,
  TaskScope.trash => s.trash,
  TaskScope.search => s.search,
  TaskScope.list => s.list,
};

Future<bool> saveAction(
  BuildContext context,
  Future<void> Function() action,
) async {
  try {
    await action();
    return true;
  } catch (error) {
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            error is TaskConflict
                ? context.words.taskConflict
                : context.words.saveError,
          ),
        ),
      );
    }
    return false;
  }
}
