import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:svoido/app/glass.dart';
import 'package:svoido/app/common.dart';
import 'package:svoido/app/design.dart';
import 'package:svoido/app/providers.dart';
import 'package:svoido/features/tasks/schedule_picker.dart';
import 'package:svoido/features/tasks/steps.dart';
import 'package:svoido/features/tasks/steps_panel.dart';
import 'package:svoido/features/tasks/task.dart';

const focusChannel = MethodChannel('app.svoido.android/focus');

class FocusScreen extends ConsumerStatefulWidget {
  const FocusScreen(this.id, {super.key});
  final String id;
  @override
  ConsumerState<FocusScreen> createState() => _FocusState();
}

class _FocusState extends ConsumerState<FocusScreen> {
  bool busy = false;
  Future<void> advance({bool defer = false, bool finish = false}) async {
    if (busy) return;
    setState(() => busy = true);
    final repo = ref.read(tasksProvider);
    final now = ref.read(localClockProvider)();
    final router = GoRouter.of(context);
    String? next;
    final ok = await saveAction(context, () async {
      if (finish) await repo.setCompleted(widget.id, true);
      if (defer) {
        await repo.applyTasks(
          {widget.id},
          TaskAction.today,
          today: calendarDay(DateTime(now.year, now.month, now.day + 1)),
        );
      }
      try {
        await focusChannel.invokeMethod<void>('stop', {'id': widget.id});
      } on MissingPluginException {
        /* No native session. */
      }
      final items = await repo.watchTasks((
        scope: TaskScope.day,
        listId: null,
        today: calendarDay(now),
        phrase: '',
        limit: 80,
      ), includeNotes: false).first;
      next = items
          .where((t) => !t.completed && t.id != widget.id)
          .firstOrNull
          ?.id;
    });
    if (!mounted) return;
    setState(() => busy = false);
    if (ok) {
      if (next == null) {
        router.pop();
      } else {
        router.pushReplacement('/focus/${Uri.encodeComponent(next!)}');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = context.words;
    final lists = ref.watch(listsProvider).asData?.value;
    final steps = ref.watch(stepsProvider(widget.id)).asData?.value;
    return GlassScaffold(
      appBar: SvoiDoDesign.pageBar(context, s.oneTask),
      body: SafeArea(
        top: false,
        child: LoadView(
          value: ref.watch(taskProvider(widget.id)),
          onRetry: () => ref.invalidate(taskProvider(widget.id)),
          data: (item) {
            if (item == null || item.deleted) {
              return Center(child: Text(s.notFound));
            }
            final draft = item.draft;
            return GlassList(
              padding: const EdgeInsets.fromLTRB(24, 16, 24, 32),
              children: [
                Text(
                  lists?.where((l) => l.id == draft.listId).firstOrNull?.name ??
                      s.inbox,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 12),
                Text(
                  draft.title,
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
                _ClockPanel(widget.id, draft.title, key: ValueKey(widget.id)),
                if (draft.note.isNotEmpty) SelectableText(draft.note),
                if (steps != null && steps.isNotEmpty) ...[
                  const SizedBox(height: 20),
                  LinearProgressIndicator(
                    value:
                        steps.where((step) => step.completed).length /
                        steps.length,
                  ),
                  StepsPanel(taskId: widget.id),
                ],
                const SizedBox(height: 20),
                if (!item.completed) ...[
                  FilledButton.icon(
                    onPressed: busy ? null : () => advance(finish: true),
                    icon: const Icon(Icons.check),
                    label: Text(s.finish),
                  ),
                  TextButton(
                    onPressed: busy ? null : () => advance(defer: true),
                    child: Text(s.focusLater),
                  ),
                ],
                TextButton(
                  onPressed: busy ? null : () => advance(),
                  child: Text(s.focusNext),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

String formatElapsed(int seconds) {
  String pad(int n) => n.toString().padLeft(2, '0');
  return [
    if (seconds >= 3600) pad(seconds ~/ 3600),
    pad(seconds ~/ 60 % 60),
    pad(seconds % 60),
  ].join(':');
}

class _ClockPanel extends StatefulWidget {
  const _ClockPanel(this.id, this.title, {super.key});
  final String title;
  final String id;
  @override
  State<_ClockPanel> createState() => _ClockState();
}

class _ClockState extends State<_ClockPanel> {
  final clock = Stopwatch();
  Timer? ticker;
  late final AppLifecycleListener life;
  int elapsed = 0, length = 0, revision = 0;
  bool active = false, failed = false;
  String? other;
  @override
  void initState() {
    super.initState();
    life = AppLifecycleListener(
      onPause: () => ticker?.cancel(),
      onResume: () => command('state'),
    );
    focusChannel.setMethodCallHandler((_) => command('state'));
    command('state');
  }

  @override
  void dispose() {
    life.dispose();
    ticker?.cancel();
    focusChannel.setMethodCallHandler(null);
    super.dispose();
  }

  Future<void> command(String name, [int minutes = 0]) async {
    try {
      if (name == 'start') {
        await reminderChannel.invokeMethod<bool>('permission');
        if (!mounted) return;
      }
      final version = ++revision;
      final data = await focusChannel.invokeMapMethod<String, dynamic>(name, {
        'id': widget.id,
        'minutes': minutes,
        if (name == 'start') 'title': widget.title,
      });
      if (!mounted) return;
      if (version != revision) return;
      ticker?.cancel();
      clock
        ..stop()
        ..reset();
      setState(() {
        failed = false;
        final id = data?['id'] as String?;
        other = id == widget.id ? null : id;
        active = id == widget.id;
        elapsed = data?['elapsed'] as int? ?? 0;
        length = data?['length'] as int? ?? 0;
        if (data?['running'] == true) {
          clock.start();
          ticker = Timer.periodic(const Duration(seconds: 1), (timer) {
            if (!mounted ||
                length > 0 && elapsed + clock.elapsedMilliseconds >= length) {
              timer.cancel();
              if (mounted) command('state');
            } else {
              setState(() {});
            }
          });
        }
      });
    } on PlatformException {
      if (mounted) setState(() => failed = true);
    } on MissingPluginException {
      if (mounted) setState(() => failed = true);
    }
  }

  Future<void> custom() async {
    var input = '';
    final minutes = await showDialog<int>(
      context: context,
      builder: (dialog) => StatefulBuilder(
        builder: (context, change) {
          final n = int.tryParse(input) ?? 0;
          return AlertDialog(
            title: Text(context.words.focusMinutes),
            content: TextField(
              autofocus: true,
              keyboardType: TextInputType.number,
              maxLength: 4,
              onChanged: (value) => change(() => input = value),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(dialog),
                child: Text(context.words.cancel),
              ),
              FilledButton(
                onPressed: n < 1 || n > 1440
                    ? null
                    : () => Navigator.pop(dialog, n),
                child: Text(context.words.focusStart),
              ),
            ],
          );
        },
      ),
    );
    if (mounted && minutes != null) await command('start', minutes);
  }

  @override
  Widget build(BuildContext context) {
    final s = context.words;
    final total = elapsed + clock.elapsedMilliseconds;
    final done = active && length > 0 && total >= length;
    final seconds = length == 0
        ? total ~/ 1000
        : ((length - total + 999) ~/ 1000).clamp(0, 86400);
    if (failed) {
      return TextButton(
        onPressed: () => command('state'),
        child: Text(s.retry),
      );
    }
    if (other != null) {
      return TextButton(
        onPressed: () =>
            context.pushReplacement('/focus/${Uri.encodeComponent(other!)}'),
        child: Text(s.focusOther),
      );
    }
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 24),
      child: Column(
        children: [
          if (active) ...[
            FittedBox(
              child: Text(
                done ? s.focusEnd : formatElapsed(seconds),
                style: Theme.of(context).textTheme.displayMedium,
              ),
            ),
            if (length > 0)
              LinearProgressIndicator(value: (total / length).clamp(0, 1)),
            Wrap(
              alignment: WrapAlignment.center,
              children: [
                if (!done)
                  TextButton(
                    onPressed: () =>
                        command(clock.isRunning ? 'pause' : 'resume'),
                    child: Text(
                      clock.isRunning ? s.focusPause : s.focusContinue,
                    ),
                  ),
                TextButton(
                  onPressed: () => command('stop'),
                  child: Text(s.focusStop),
                ),
              ],
            ),
          ],
          if (!active || done)
            Wrap(
              alignment: WrapAlignment.center,
              spacing: 8,
              children: [
                for (final n in [25, 50, 5, 10])
                  ActionChip(
                    label: Text(n < 25 ? '${s.focusBreak} · $n:00' : '$n:00'),
                    onPressed: () => command('start', n),
                  ),
                ActionChip(
                  label: Text(s.stopwatch),
                  onPressed: () => command('start'),
                ),
                ActionChip(label: Text(s.customTime), onPressed: custom),
              ],
            ),
        ],
      ),
    );
  }
}
