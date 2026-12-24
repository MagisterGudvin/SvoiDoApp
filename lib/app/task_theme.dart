import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:svoido/app/backdrop.dart';
import 'package:svoido/app/design.dart';
import 'package:svoido/app/providers.dart';
import 'package:svoido/features/profile/profile.dart';
import 'package:svoido/features/settings/appearance_store.dart';

({ThemeData theme, int opacity}) taskPresentation(
  BuildContext context,
  WidgetRef ref,
  String id,
) {
  final app = Theme.of(context);
  final light = app.brightness == Brightness.light;
  // Wallpaper owns the full style. Rebuild the task screen only when the
  // visible palette or opacity changes, including on first local read.
  palette(AppearanceStyle value) {
    final selected = value.forLight(light);
    return (
      accent: selected.accent,
      rgb: selected.rgb,
      opacity: selected.opacity,
    );
  }

  final global = ref.watch(
    appearanceProvider(null).select(
      (result) => palette(result.asData?.value ?? const AppearanceStyle()),
    ),
  );
  final style = ref.watch(
    appearanceProvider(id).select((result) {
      final own = result.asData?.value;
      return own == null ? global : palette(own);
    }),
  );
  final amoled =
      ref.watch(profileProvider).asData?.value?.theme == DisplayTheme.amoled;
  return (
    opacity: style.opacity,
    theme: global.accent == style.accent && global.rgb == style.rgb
        ? app
        : SvoiDoDesign.theme(
            app.brightness,
            accent: style.accent,
            rgb: style.rgb,
            amoled: amoled,
          ),
  );
}

/// Animate the shared controls. The pages themselves travel with their own theme.
class TaskTabTheme extends StatelessWidget {
  const TaskTabTheme({required this.motion, required this.child, super.key});
  final TabMotion motion;
  final Widget child;

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: motion.controller.animation!,
    child: child,
    builder: (context, child) => Consumer(
      child: child,
      builder: (context, ref, child) {
        final frame = motion.frame;
        final reduced = MediaQuery.disableAnimationsOf(context);
        final id = reduced
            ? motion.ids[motion.controller.index]
            : frame.progress == 1
            ? frame.to
            : frame.from;
        final first = taskPresentation(context, ref, id).theme;
        var theme = first;
        if (!reduced && frame.progress > 0 && frame.progress < 1) {
          final second = taskPresentation(context, ref, frame.to).theme;
          if (first.colorScheme != second.colorScheme) {
            theme = first.copyWith(
              colorScheme: ColorScheme.lerp(
                first.colorScheme,
                second.colorScheme,
                frame.progress,
              ),
            );
          }
        }
        return Theme(data: theme, child: child!);
      },
    ),
  );
}
