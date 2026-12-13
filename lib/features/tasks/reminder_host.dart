import 'dart:async';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:svoido/app/design.dart';
import 'package:svoido/app/providers.dart';
import 'package:svoido/features/tasks/schedule_picker.dart';
import 'package:svoido/features/tasks/task.dart';

class ReminderHost extends ConsumerStatefulWidget {
  const ReminderHost({required this.router, required this.child, super.key});
  final GoRouter router;
  final Widget child;
  @override
  ConsumerState<ReminderHost> createState() => _ReminderHostState();
}

class _ReminderHostState extends ConsumerState<ReminderHost> {
  StreamSubscription<List<TaskItem>>? stream;
  AppLifecycleListener? lifecycle;
  List<TaskItem>? latest;
  @override
  void initState() {
    super.initState();
    if (!Platform.isAndroid) return;
    reminderChannel.setMethodCallHandler((call) async {
      if (call.method == 'incoming') await consume();
      if (call.method == "workspaceChanged" && mounted) {
        final db = ref.read(databaseProvider);
        db.markTablesUpdated({
          db.tasks,
          db.taskLists,
          db.listGroups,
          db.taskSteps,
          db.diskLink,
          db.syncOperations,
          db.localIdentity,
        });
      }
    });
    lifecycle = AppLifecycleListener(onResume: refresh);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      stream = ref.read(tasksProvider).watchReminders().listen((tasks) {
        latest = tasks;
        sync();
      }, onError: (_) => error());
      refresh();
    });
  }

  void error() {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(context.words.alarmError)));
  }

  Future<void> consume() async {
    try {
      final info = await reminderChannel.invokeMapMethod<String, String>(
        'consume',
      );
      if (info == null || !mounted) return;
      final id = info['id']!;
      final repo = ref.read(tasksProvider);
      final item = await repo.watchTask(id).first;
      if (!mounted ||
          item == null ||
          item.deleted ||
          item.completed ||
          item.draft.reminder != info['time']) {
        return;
      }
      if (info['action'] == 'finish') {
        await repo.setCompleted(id, true);
      } else {
        widget.router.push('/task/${Uri.encodeComponent(id)}');
      }
    } catch (_) {
      error();
    }
  }

  Future<void> refresh() async {
    await consume();
    if (!mounted) return;
    try {
      await reminderChannel.invokeMethod<void>('restore');
    } on PlatformException {
      error();
    }
  }

  Future<void> sync() async {
    if (!mounted || latest == null) return;
    final s = context.words;
    try {
      await reminderChannel.invokeMethod<void>('sync', [
        for (final task in latest!)
          {
            'id': task.id,
            'title': task.draft.title,
            'time': task.draft.reminder!,
            'label': s.reminder,
            'finish': s.finish,
            'snooze': s.snooze,
            'open': s.openTask,
          },
      ]);
    } on PlatformException {
      error();
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (Platform.isAndroid) {
      Localizations.localeOf(context);
      sync();
    }
  }

  @override
  void dispose() {
    if (Platform.isAndroid) reminderChannel.setMethodCallHandler(null);
    lifecycle?.dispose();
    stream?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
