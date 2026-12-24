import 'package:svoido/core/storage/database.dart' show JournalSizeError;
import 'package:flutter/foundation.dart'
    show TargetPlatform, defaultTargetPlatform;
import 'package:material_ui/material_ui.dart';
import 'package:svoido/features/profile/profile.dart';
import 'package:svoido/features/tasks/task.dart';
import 'package:svoido/l10n/strings.dart';

extension SvoiDoStrings on BuildContext {
  Strings get words => Strings.of(this)!;
}

class SvoiDoDesign {
  static bool shortLandscape(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    return size.height <= 420 && size.width >= 480;
  }

  static const toolbar = 56.0;
  static const titleInset = 2.0;

  // Reserve space for navigation, actions and cutouts. Keep a separate
  // two-line heading if an inline label would have to be truncated.
  static bool fitsToolbar(
    BuildContext context,
    String label, {
    required int actions,
    double extra = 0,
  }) {
    final media = MediaQuery.sizeOf(context);
    final space =
        media.width -
        MediaQuery.paddingOf(context).horizontal -
        (Navigator.canPop(context) ? kToolbarHeight : 0) -
        2 * gutter -
        actions * tapSize -
        extra;
    if (space <= 0) return false;
    final painter = TextPainter(
      text: TextSpan(
        text: label,
        style:
            Theme.of(context).textTheme.titleLarge?.merge(screenTitle) ??
            screenTitle,
      ),
      textScaler: MediaQuery.textScalerOf(context),
      textDirection: Directionality.of(context),
      maxLines: 1,
    )..layout(maxWidth: space);
    final fits = !painter.didExceedMaxLines && painter.height <= toolbar - 4;
    painter.dispose();
    return fits;
  }

  static Widget heading(BuildContext context, String label) => Semantics(
    header: true,
    child: Text(
      label,
      maxLines: 2,
      overflow: TextOverflow.ellipsis,
      style: shortLandscape(context) ? sectionTitle : screenTitle,
    ),
  );

  // Keep the full two-line layout for long names and large text.
  static PreferredSizeWidget pageBar(
    BuildContext context,
    String label, {
    Widget? leading,
    List<Widget>? actions,
    Color? backgroundColor,
  }) {
    if (shortLandscape(context)) {
      return AppBar(
        leading: leading,
        backgroundColor: backgroundColor,
        title: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis),
        actions: actions,
      );
    }
    if (fitsToolbar(
      context,
      label,
      extra: leading == null ? 0 : kToolbarHeight,
      actions: actions?.length ?? 0,
    )) {
      return AppBar(
        leading: leading,
        centerTitle: false,
        titleSpacing: gutter,
        backgroundColor: backgroundColor,
        title: heading(context, label),
        actions: actions,
      );
    }
    final top = MediaQuery.paddingOf(context).top;
    final maxTitle = MediaQuery.textScalerOf(context).scale(30) * 3;
    return PreferredSize(
      preferredSize: Size.fromHeight(
        toolbar + titleInset + maxTitle + compactGap,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            height: toolbar + top,
            child: AppBar(
              leading: leading,
              toolbarHeight: toolbar,
              actions: actions,
              backgroundColor: backgroundColor,
            ),
          ),
          SafeArea(
            top: false,
            bottom: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(
                gutter,
                titleInset,
                gutter,
                compactGap,
              ),
              child: heading(context, label),
            ),
          ),
        ],
      ),
    );
  }

  static const tapSize = 48.0;
  static const gutter = 16.0;
  static const actionGap = 12.0;
  static const compactGap = 8.0;
  static const footerPadding = EdgeInsets.fromLTRB(gutter, 8, gutter, 12);

  // Material's OverflowBar otherwise drops the gap when actions stack.
  static Widget dialog({
    required Text title,
    Widget? content,
    required List<Widget> actions,
    bool hasInput = false,
  }) => Builder(
    builder: (context) {
      final height = MediaQuery.sizeOf(context).height;
      final inset = hasInput ? MediaQuery.viewInsetsOf(context).bottom : 0.0;
      final compact = inset > 0 && height - inset < 260;
      // Keep the field mounted when the IME opens. In a short window the
      // actions scroll with the form instead of covering its input.
      return AlertDialog(
        scrollable: true,
        constraints: hasInput && shortLandscape(context)
            ? const BoxConstraints(minWidth: 440, maxWidth: 480)
            : null,
        semanticLabel: compact ? title.data : null,
        title: Offstage(offstage: compact, child: title),
        titlePadding: compact ? EdgeInsets.zero : null,
        insetPadding: compact
            ? const EdgeInsets.symmetric(horizontal: 16, vertical: 8)
            : null,
        contentPadding: compact
            ? const EdgeInsets.symmetric(horizontal: 16, vertical: 12)
            : null,
        content: content == null
            ? null
            : Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: compactGap,
                children: [
                  content,
                  if (compact)
                    OverflowBar(
                      alignment: MainAxisAlignment.end,
                      spacing: compactGap,
                      overflowSpacing: compactGap,
                      children: actions,
                    ),
                ],
              ),
        actionsOverflowButtonSpacing: compactGap,
        actions: compact ? null : actions,
      );
    },
  );

  static const tileRadius = BorderRadius.all(Radius.circular(12));
  static const smallRadius = BorderRadius.all(Radius.circular(8));
  static const screenTitle = TextStyle(
    fontSize: 30,
    fontWeight: FontWeight.w700,
    letterSpacing: -.8,
    height: 1.16,
  );
  static const sectionTitle = TextStyle(
    fontFamily: 'Roboto',
    fontSize: 20,
    fontWeight: FontWeight.w600,
    letterSpacing: -.4,
  );
  static const lightCanvas = Color(0xfff3f5fc);
  static const darkCanvas = Color(0xff171c26);

  static const controlRadius = BorderRadius.all(Radius.circular(16));
  static const cardCorner = Radius.circular(16);
  static const panelCorner = Radius.circular(20);
  static const motion = Duration(milliseconds: 180);
  static const easing = Curves.easeOutCubic;
  static ShapeDecoration tabIndicator(ColorScheme colors) => ShapeDecoration(
    shape: const StadiumBorder(),
    color: colors.primary.withValues(
      alpha: colors.brightness == Brightness.dark ? 0.18 : 0.12,
    ),
  );

  static const tabDuration = Duration(milliseconds: 190);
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
    Color(0xff6698ff),
    Color(0xff79d9af),
    Color(0xffffcd6c),
    Color(0xffffa68c),
    Color(0xffe6a0ef),
  ];
  static const lightAccents = [
    Color(0xff5845a6),
    Color(0xff1463f3),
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

  // Seed colour generation is expensive. Bound the cache even while the
  // user previews arbitrary RGB values, retaining both app palettes.
  static final _themes =
      <(Brightness, bool, int, int?, TargetPlatform), ThemeData>{};

  static ThemeData theme(
    Brightness brightness, {
    bool amoled = false,
    int accent = 1,
    int? rgb,
  }) {
    final key = (brightness, amoled, accent, rgb, defaultTargetPlatform);
    final cached = _themes[key];
    if (cached != null) return cached;
    if (_themes.length >= 4) _themes.remove(_themes.keys.first);
    return _themes[key] = _buildTheme(
      brightness,
      amoled: amoled,
      accent: accent,
      rgb: rgb,
    );
  }

  // Keep keyboard focus and mouse hover, including on controls with local styles.
  static final touchOverlay = WidgetStateProperty.resolveWith<Color?>(
    (states) =>
        states.contains(WidgetState.pressed) ? Colors.transparent : null,
  );

  static ThemeData _buildTheme(
    Brightness brightness, {
    bool amoled = false,
    int accent = 1,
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
          primaryContainer: !dark && rgb == null && accent == 1
              ? const Color(0xffdce7ff)
              : Color.alphaBlend(
                  primary.withValues(alpha: .16),
                  dark ? darkCanvas : Colors.white,
                ),
          onPrimaryContainer: Color.lerp(
            primary,
            dark ? Colors.white : Colors.black,
            .22,
          ),

          onPrimary: dark ? const Color(0xff101929) : Colors.white,
          surface: dark ? (amoled ? Colors.black : darkCanvas) : lightCanvas,
          surfaceContainer: dark
              ? const Color(0xff252c38)
              : const Color(0xffffffff),
          surfaceContainerHigh: dark
              ? const Color(0xff303848)
              : const Color(0xffeef2fa),
          onSurface: dark ? const Color(0xfff5f7fc) : const Color(0xff111827),
          onSurfaceVariant: dark
              ? const Color(0xffa7b1c2)
              : const Color(0xff58677e),
          outlineVariant: dark
              ? const Color(0xff343d4c)
              : const Color(0xffe5e9f2),
          tertiary: dark ? const Color(0xff81e0d0) : const Color(0xff176957),
        );
    final border = OutlineInputBorder(
      borderRadius: controlRadius,
      borderSide: BorderSide(color: scheme.outlineVariant),
    );
    const panel = RoundedRectangleBorder(
      borderRadius: BorderRadius.all(cardCorner),
    );
    const floating = RoundedRectangleBorder(
      borderRadius: BorderRadius.all(panelCorner),
    );
    final notice = dark
        ? Color.lerp(scheme.surfaceContainer, scheme.surfaceContainerHigh, .4)!
        : Color.alphaBlend(
            primary.withValues(alpha: .07),
            scheme.surfaceContainer,
          );
    return ThemeData(
      fontFamily: 'Roboto',
      cardTheme: CardThemeData(
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: panel,
        color: scheme.surfaceContainer,
      ),
      listTileTheme: const ListTileThemeData(shape: panel),
      splashFactory: NoSplash.splashFactory,
      highlightColor: Colors.transparent,
      splashColor: Colors.transparent,
      tabBarTheme: TabBarThemeData(overlayColor: touchOverlay),
      chipTheme: const ChipThemeData(pressElevation: 0),
      switchTheme: SwitchThemeData(overlayColor: touchOverlay),
      sliderTheme: SliderThemeData(
        overlayColor: WidgetStateColor.resolveWith(
          (states) =>
              states.contains(WidgetState.focused) ||
                  states.contains(WidgetState.hovered)
              ? primary.withValues(alpha: .1)
              : Colors.transparent,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          minimumSize: const Size(64, tapSize),
          shape: const RoundedRectangleBorder(borderRadius: controlRadius),
        ).copyWith(overlayColor: touchOverlay),
      ),
      datePickerTheme: DatePickerThemeData(
        dayOverlayColor: touchOverlay,
        yearOverlayColor: touchOverlay,
        rangeSelectionOverlayColor: touchOverlay,
        backgroundColor: scheme.surfaceContainer,
        shape: floating,
      ),
      timePickerTheme: TimePickerThemeData(
        backgroundColor: scheme.surfaceContainer,
        shape: floating,
      ),
      checkboxTheme: CheckboxThemeData(
        overlayColor: touchOverlay,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: notice,
        contentTextStyle: TextStyle(
          fontFamily: "Roboto",
          color: scheme.onSurface,
          fontSize: 15,
        ),
        actionTextColor: scheme.onPrimaryContainer,
        shape: floating.copyWith(
          side: BorderSide(color: scheme.outlineVariant),
        ),
        elevation: 0,
        insetPadding: const EdgeInsets.all(gutter),
      ),
      popupMenuTheme: PopupMenuThemeData(
        color: scheme.surfaceContainer,
        shape: panel,
        elevation: 3,
      ),
      iconButtonTheme: IconButtonThemeData(
        style: IconButton.styleFrom(minimumSize: const Size.square(tapSize))
            .copyWith(overlayColor: touchOverlay),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          minimumSize: const Size(64, tapSize),
          shape: const RoundedRectangleBorder(borderRadius: controlRadius),
        ).copyWith(overlayColor: touchOverlay),
      ),
      colorScheme: scheme,
      scaffoldBackgroundColor: scheme.surface,
      appBarTheme: AppBarTheme(
        backgroundColor: Colors.transparent,
        foregroundColor: scheme.onSurface,
        titleTextStyle: sectionTitle.copyWith(color: scheme.onSurface),
        scrolledUnderElevation: 0,
        centerTitle: false,
      ),
      dialogTheme: DialogThemeData(
        titleTextStyle: sectionTitle.copyWith(color: scheme.onSurface),
        actionsPadding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
        backgroundColor: scheme.surfaceContainer,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.all(panelCorner),
        ),
        insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
        constraints: const BoxConstraints(minWidth: 280, maxWidth: 480),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          textStyle: const TextStyle(
            fontFamily: "Roboto",
            fontSize: 16,
            fontWeight: FontWeight.w600,
          ),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          minimumSize: const Size(64, tapSize),
          shape: const RoundedRectangleBorder(borderRadius: controlRadius),
        ).copyWith(overlayColor: touchOverlay),
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        elevation: 0,
        highlightElevation: 0,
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
        filled: true,
        fillColor: scheme.surfaceContainer,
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

// PopupMenuItem owns an InkWell outside its child, so rounding the label
// alone cannot constrain the pressed state.
class RoundedMenuItem<T> extends PopupMenuItem<T> {
  const RoundedMenuItem({
    super.key,
    required super.value,
    required super.child,
  });

  @override
  PopupMenuItemState<T, RoundedMenuItem<T>> createState() =>
      _RoundedMenuState<T>();
}

class _RoundedMenuState<T> extends PopupMenuItemState<T, RoundedMenuItem<T>> {
  @override
  Widget build(BuildContext context) => Material(
    type: MaterialType.transparency,
    borderRadius: SvoiDoDesign.tileRadius,
    clipBehavior: Clip.antiAlias,
    child: super.build(context),
  );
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
          colors: [Color(0xff1463f3), Color(0xff0d60f9)],
        ).createShader(tile),
    );
    final stroke = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = 15
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    canvas.drawPath(
      Path()
        ..moveTo(27, 46)
        ..lineTo(45, 64)
        ..lineTo(70, 32),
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
  TaskScope.planned => s.navPlan,
  TaskScope.all => s.allTasks,
  TaskScope.done => s.done,
  TaskScope.trash => s.trash,
  TaskScope.search => s.search,
  TaskScope.list => s.list,
};

Future<bool> saveAction(
  BuildContext context,
  Future<void> Function() action, {
  String? conflictMessage,
}) async {
  try {
    await action();
    return true;
  } catch (error) {
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            error is JournalSizeError
                ? context.words.largeNote
                : error is FormatException && error.message == 'name'
                ? context.words.longName
                : error is TaskConflict
                ? conflictMessage ?? context.words.taskConflict
                : context.words.saveError,
          ),
        ),
      );
    }
    return false;
  }
}
