import 'dart:async';

import 'package:svoido/l10n/strings.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:svoido/app/design.dart';

class CreateButton extends StatelessWidget {
  const CreateButton({
    required this.label,
    required this.onPressed,
    this.icon = Icons.add_rounded,
    super.key,
  });
  final IconData icon;

  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    const iconSize = 26.0;
    const gap = SvoiDoDesign.compactGap;
    return FilledButton.tonal(
      style: FilledButton.styleFrom(
        // The tab controller already supplies the intermediate colors.
        animationDuration: Duration.zero,
        backgroundColor: colors.primaryContainer,
        foregroundColor: colors.onPrimaryContainer,
      ).copyWith(overlayColor: SvoiDoDesign.touchOverlay),
      onPressed: onPressed,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, size: iconSize),
          const SizedBox(width: gap),
          Flexible(child: Text(label, textAlign: TextAlign.center)),
          // Balance the leading icon so the text stays on the button axis.
          const SizedBox(width: iconSize + gap),
        ],
      ),
    );
  }
}

/// Only this padding needs a new widget at each keyboard animation tick.
class KeyboardInset extends StatelessWidget {
  const KeyboardInset({required this.child, super.key});
  final Widget child;

  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
    child: child,
  );
}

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
  List<({T value, String label})> options, {
  Widget Function(T)? leading,
}) => showModalBottomSheet<T>(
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
          leading: leading?.call(option.value),
          title: Text(option.label),
          onTap: () => Navigator.pop(context, option.value),
        ),
    ],
  ),
);

Future<bool> confirmDiscard(BuildContext context) async =>
    await showDialog<bool>(
      context: context,
      builder: (context) => SvoiDoDesign.dialog(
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
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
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
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  borderRadius: SvoiDoDesign.tileRadius,
                  color: colors.primary.withValues(alpha: .12),
                ),
                child: Icon(icon, color: colors.onSurface),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      message,
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    if (subject != null)
                      Text(
                        subject,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: colors.onSurfaceVariant,
                        ),
                      ),
                    if (Strings.of(context) != null)
                      ExcludeSemantics(
                        child: ValueListenableBuilder(
                          valueListenable: visibleAt,
                          builder: (_, start, _) =>
                              _SecondsLeft(duration, start),
                        ),
                      ),
                  ],
                ),
              ),
            ],
          );
          final action = TextButton(
            style: TextButton.styleFrom(
              foregroundColor: colors.onPrimaryContainer,
              padding: const EdgeInsets.symmetric(horizontal: 4),
            ).copyWith(overlayColor: SvoiDoDesign.touchOverlay),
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

// Keep the spoken message stable. Only this label needs second ticks.
class _SecondsLeft extends StatefulWidget {
  const _SecondsLeft(this.duration, this.start);
  final Duration duration;
  final Duration? start;
  @override
  State<_SecondsLeft> createState() => _SecondsLeftState();
}

class _SecondsLeftState extends State<_SecondsLeft> {
  Timer? timer;
  late int seconds;
  @override
  void initState() {
    super.initState();
    schedule();
  }

  @override
  void didUpdateWidget(_SecondsLeft old) {
    super.didUpdateWidget(old);
    if (old.start != widget.start || old.duration != widget.duration) {
      schedule();
    }
  }

  void schedule() {
    timer?.cancel();
    final start = widget.start;
    final elapsed = start == null
        ? Duration.zero
        : WidgetsBinding.instance.currentFrameTimeStamp - start;
    final remaining = widget.duration - elapsed;
    seconds = (remaining.inMilliseconds / 1000).ceil().clamp(
      0,
      widget.duration.inSeconds + 1,
    );
    if (start == null || seconds <= 1) return;
    final initial = seconds;
    timer = Timer.periodic(const Duration(seconds: 1), (tick) {
      final next = initial - tick.tick;
      if (next <= 1) tick.cancel();
      setState(() => seconds = next < 1 ? 1 : next);
    });
  }

  @override
  void dispose() {
    timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Text(
      context.words.undoClock(seconds),
      style: theme.textTheme.bodySmall?.copyWith(
        color: theme.colorScheme.onSurfaceVariant,
      ),
    );
  }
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
