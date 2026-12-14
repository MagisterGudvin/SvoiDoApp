import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:svoido/app/design.dart';

class LoadView<T> extends StatelessWidget {
  const LoadView({
    required this.value,
    required this.onRetry,
    required this.data,
    super.key,
  });
  final AsyncValue<T> value;
  final VoidCallback onRetry;
  final Widget Function(T) data;
  @override
  Widget build(BuildContext context) => value.when(
    data: data,
    loading: () => const Center(child: CircularProgressIndicator()),
    error: (_, _) => Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Semantics(
            liveRegion: true,
            child: Text(
              context.words.storageError,
              textAlign: TextAlign.center,
            ),
          ),
          TextButton(onPressed: onRetry, child: Text(context.words.retry)),
        ],
      ),
    ),
  );
}

Future<T?> choose<T>(
  BuildContext context,
  String title,
  List<({T value, String label})> options,
) => showModalBottomSheet<T>(
  context: context,
  useSafeArea: true,
  sheetAnimationStyle: SvoiDoDesign.sheetMotion(context),
  showDragHandle: true,
  builder: (context) => ListView(
    shrinkWrap: true,
    children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
        child: Semantics(
          header: true,
          child: Text(title, style: Theme.of(context).textTheme.titleLarge),
        ),
      ),
      for (final option in options)
        ListTile(
          title: Text(option.label),
          onTap: () => Navigator.pop(context, option.value),
        ),
    ],
  ),
);

Future<bool> confirmDiscard(BuildContext context) async =>
    await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(context.words.discardDraft),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(context.words.keepEditing),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(context.words.discard),
          ),
        ],
      ),
    ) ??
    false;

const _accessibility = MethodChannel('app.svoido.android/accessibility');

Future<Duration> _undoDuration(bool accessible) async {
  final minimum = accessible ? 30000 : 5000;
  try {
    final ms = await _accessibility.invokeMethod<int>('timeout', minimum);
    if (ms != null && ms > minimum) return Duration(milliseconds: ms);
  } on MissingPluginException {
    // Widget tests and non-Android hosts.
  } on PlatformException {
    // Retain the accessible fallback even if Android cannot answer.
  }
  return Duration(milliseconds: minimum);
}

/// Let ScaffoldMessenger queue each operation and start its own timeout only
/// when visible. Capturing the callback here keeps it independent of the route.
Future<void> showTaskUndo(
  ScaffoldMessengerState messenger,
  String message,
  String label,
  String error,
  Future<void> Function() undo, {
  String? subject,
  IconData icon = Icons.delete_outline,
}) async {
  final duration = await _undoDuration(
    MediaQuery.accessibleNavigationOf(messenger.context),
  );
  if (!messenger.mounted) return;
  // A route transition can also build the content inside a Hero overlay.
  // Share the original start time without depending on its widget ancestors.
  final visibleAt = ValueNotifier<Duration?>(null);
  var used = false;
  messenger.showSnackBar(
    SnackBar(
      padding: const EdgeInsets.fromLTRB(14, 8, 14, 12),
      persist: false,
      duration: duration,
      onVisible: () {
        WidgetsBinding.instance.addPostFrameCallback((time) {
          visibleAt.value ??= time;
        });
      },
      content: Builder(
        builder: (context) {
          final theme = Theme.of(context);
          final colors = theme.colorScheme;
          final large = MediaQuery.textScalerOf(context).scale(14) > 19;
          final title = Row(
            children: [
              Icon(icon, color: colors.onSurfaceVariant),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(message, style: theme.textTheme.titleMedium),
                    if (subject != null)
                      Text(
                        subject,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: colors.onSurfaceVariant,
                        ),
                      ),
                  ],
                ),
              ),
            ],
          );
          final action = TextButton(
            onPressed: () async {
              if (used) return;
              used = true;
              messenger.hideCurrentSnackBar(
                reason: SnackBarClosedReason.action,
              );
              try {
                await undo();
              } catch (_) {
                if (messenger.mounted) {
                  messenger.showSnackBar(SnackBar(content: Text(error)));
                }
              }
            },
            child: Text(label),
          );
          return Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (large) ...[
                title,
                Align(alignment: AlignmentDirectional.centerEnd, child: action),
              ] else
                Row(
                  children: [
                    Expanded(child: title),
                    action,
                  ],
                ),
              if (!MediaQuery.disableAnimationsOf(context)) ...[
                const SizedBox(height: 6),
                RepaintBoundary(
                  child: ValueListenableBuilder(
                    valueListenable: visibleAt,
                    builder: (_, start, _) => start == null
                        ? SizedBox(
                            height: 3,
                            width: double.infinity,
                            child: ColoredBox(color: colors.primary),
                          )
                        : _Countdown(duration, start),
                  ),
                ),
              ],
            ],
          );
        },
      ),
    ),
    // A zero-duration transition advances the queue synchronously before
    // ScaffoldMessenger clears the previous timer. Keep the controller stable
    // and let Flutter shorten transitions automatically under reduced motion.
    snackBarAnimationStyle: const AnimationStyle(
      duration: SvoiDoDesign.menuDuration,
      reverseDuration: SvoiDoDesign.microDuration,
    ),
  );
}

class _Countdown extends StatefulWidget {
  const _Countdown(this.duration, this.start);
  final Duration duration, start;
  @override
  State<_Countdown> createState() => _CountdownState();
}

class _CountdownState extends State<_Countdown>
    with SingleTickerProviderStateMixin {
  late final progress = AnimationController(
    vsync: this,
    duration: widget.duration,
    animationBehavior: AnimationBehavior.preserve,
  );

  @override
  void initState() {
    super.initState();
    final elapsed =
        WidgetsBinding.instance.currentFrameTimeStamp - widget.start;
    progress.forward(
      from: (elapsed.inMicroseconds / widget.duration.inMicroseconds).clamp(
        0.0,
        1.0,
      ),
    );
  }

  @override
  void dispose() {
    progress.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final color = Theme.of(context).colorScheme.primary;
    return CustomPaint(
      size: const Size(double.infinity, 3),
      painter: _TimeBar(progress, color),
    );
  }
}

class _TimeBar extends CustomPainter {
  _TimeBar(this.progress, this.color) : super(repaint: progress);
  final Animation<double> progress;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final brush = Paint()
      ..strokeCap = StrokeCap.round
      ..strokeWidth = size.height
      ..color = color.withValues(alpha: .22);
    final start = Offset(size.height / 2, size.height / 2);
    final end = Offset(size.width - start.dx, start.dy);
    canvas.drawLine(start, end, brush);
    canvas.drawLine(
      start,
      Offset.lerp(end, start, progress.value)!,
      brush..color = color,
    );
  }

  @override
  bool shouldRepaint(_TimeBar old) =>
      color != old.color || progress != old.progress;
}
