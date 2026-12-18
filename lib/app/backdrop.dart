import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:svoido/app/design.dart';
import 'package:svoido/app/landscape.dart';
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

class TaskCardSurface extends StatelessWidget {
  const TaskCardSurface({
    required this.child,
    required this.opacity,
    this.borderRadius,
    super.key,
  });
  final Widget child;
  final int opacity;
  final BorderRadius? borderRadius;
  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Material(
      color: colors.surfaceContainer.withValues(alpha: opacity / 100),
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
      painter: LandscapePainter(
        style.motif,
        dark,
        style.accent == 0 && style.rgb == null ? null : tint,
      ),
      isComplex: !compact,
    );
    final placeholder = ColoredBox(
      color: Theme.of(context).scaffoldBackgroundColor,
    );
    Widget background = loading || style.motif == 5 ? placeholder : fallback;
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
          Positioned.fill(
            child: background == fallback || wall.kind == WallKind.photo
                ? RepaintBoundary(child: background)
                : background,
          ),
          if (custom && wall.shade > 0)
            Positioned.fill(
              child: ColoredBox(
                color: Colors.black.withValues(alpha: wall.shade / 100),
              ),
            ),
          if (child != null && background != placeholder)
            Positioned.fill(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      (dark ? Colors.black : Colors.white).withValues(
                        alpha: dark ? .76 : .86,
                      ),
                      (dark ? Colors.black : Colors.white).withValues(
                        alpha: custom ? (dark ? .58 : .72) : (dark ? .56 : .6),
                      ),
                      (dark ? Colors.black : Colors.white).withValues(
                        alpha: custom ? (dark ? .56 : .71) : .55,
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
