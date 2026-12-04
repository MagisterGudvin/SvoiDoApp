import 'package:material_ui/material_ui.dart';
import 'package:svoido/features/profile/profile.dart';
import 'package:svoido/features/tasks/task.dart';
import 'package:svoido/l10n/strings.dart';

extension SvoiDoStrings on BuildContext {
  Strings get words => Strings.of(this)!;
}

class SvoiDoDesign {
  static const seed = Color(0xff386657);
  static ThemeData theme(Brightness brightness, {bool amoled = false}) {
    final colors = ColorScheme.fromSeed(
      seedColor: seed,
      brightness: brightness,
    );
    final scheme = amoled ? colors.copyWith(surface: Colors.black) : colors;
    return ThemeData(
      colorScheme: scheme,
      scaffoldBackgroundColor: scheme.surface,
      inputDecorationTheme: const InputDecorationTheme(
        border: OutlineInputBorder(),
      ),
      dividerTheme: DividerThemeData(color: scheme.outlineVariant),
    );
  }

  static ThemeMode mode(DisplayTheme? selected) => switch (selected) {
    DisplayTheme.light => ThemeMode.light,
    DisplayTheme.dark || DisplayTheme.amoled => ThemeMode.dark,
    _ => ThemeMode.system,
  };
}

class BrandMark extends StatelessWidget {
  const BrandMark({super.key});
  @override
  Widget build(BuildContext context) => const ExcludeSemantics(
    child: SizedBox.square(
      dimension: 64,
      child: CustomPaint(painter: _MarkPainter()),
    ),
  );
}

class _MarkPainter extends CustomPainter {
  const _MarkPainter();
  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 96, size.height / 96);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(0, 0, 96, 96),
        const Radius.circular(22),
      ),
      Paint()..color = const Color(0xff234d43),
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(19, 20, 48, 57),
        const Radius.circular(7),
      ),
      Paint()..color = const Color(0xffe5f4cc),
    );
    final stroke = Paint()
      ..color = SvoiDoDesign.seed
      ..style = PaintingStyle.stroke
      ..strokeWidth = 6
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    canvas.drawPath(
      Path()
        ..moveTo(31, 48)
        ..lineTo(41, 58)
        ..lineTo(63, 34),
      stroke,
    );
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
  } catch (_) {
    if (context.mounted) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(context.words.saveError)));
    }
    return false;
  }
}
