import 'package:svoido/features/tasks/planner_panels.dart';
import 'package:svoido/features/tasks/task_entry.dart';
import 'package:svoido/features/tasks/day_widget.dart';

import 'dart:async';
import 'dart:convert';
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
  StreamSubscription<List<AlarmEntry>>? stream;
  AppLifecycleListener? lifecycle;
  List<AlarmEntry>? latest;
  Locale? alarmLocale;
  StreamSubscription<Object?>? panelChanges;
  Timer? panelDelay;
  bool widgetInstalled = false;
  void queuePanels() {
    panelDelay?.cancel();
    panelDelay = Timer(const Duration(milliseconds: 150), () async {
      if (!mounted) return;
      try {
        await publishPanels(
          ref.read(databaseProvider),
          context.words,
          reminderChannel,
        );
      } on Exception {
        /* Refresh next time the launcher or workspace resumes. */
      }
    });
  }

  Future<void> checkPanels() async {
    try {
      final all = await reminderChannel.invokeMapMethod<String, String>(
        'panels',
      );
      if (!mounted) return;
      if (all == null ||
          !all.values.any((raw) => jsonDecode(raw)['kind'] != 'focus')) {
        await panelChanges?.cancel();
        panelChanges = null;
        return;
      }
      final db = ref.read(databaseProvider);
      panelChanges ??= db.tableUpdates().listen((changes) {
        if (changes.any(
          (e) =>
              e.table == 'tasks' ||
              e.table == 'task_lists' ||
              e.table == 'local_identity',
        )) {
          queuePanels();
        }
      });
      queuePanels();
    } on Exception {
      /* No widget on this launcher. */
    }
  }

  (String, String, List<TaskItem>)? lastPanel;

  Future<void> checkWidget() async {
    try {
      final installed =
          await reminderChannel.invokeMethod<bool>('dayInstalled') ?? false;
      if (mounted && installed != widgetInstalled) {
        lastPanel = null;
        setState(() => widgetInstalled = installed);
      }
    } on PlatformException {
      // Keep the last known launcher state until the next resume.
    }
  }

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
      stream = ref.read(tasksProvider).watchAlarmSchedule().listen((tasks) {
        final first = latest == null;
        latest = tasks;
        sync(restore: first);
      }, onError: (_) => error());
      refresh(startup: true);
    });
  }

  void error() {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(context.words.alarmError)));
  }

  Future<void> consume() async {
    try {
      final entry = await reminderChannel.invokeMapMethod<String, String>(
        'taskEntry',
      );
      if (!mounted) return;
      if (entry != null) {
        await openTaskEntry(widget.router, entry);
        return;
      }
      final target = await reminderChannel.invokeMethod<String>(
        'dayDestination',
      );
      if (!mounted) return;
      if (target == 'day' || target == 'add') {
        widget.router.push(target == 'add' ? '/view/day?add=1' : '/view/day');
        return;
      }
      if (target != null &&
          RegExp(
            r'^(?:(?:task|focus|list)/[a-zA-Z0-9_-]{1,160}|panel/[0-9]+|view/(?:inbox|planned))$',
          ).hasMatch(target)) {
        widget.router.push('/$target');
        return;
      }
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

  Future<void> refresh({bool startup = false}) async {
    unawaited(checkWidget());
    unawaited(checkPanels());
    await consume();
    // Never re-arm cached alarms before SQLite has removed obsolete records.
    if (!mounted || startup || latest == null) return;
    try {
      await reminderChannel.invokeMethod<void>('restore');
    } on PlatformException {
      error();
    }
  }

  Future<void> sync({bool restore = false}) async {
    if (!mounted || latest == null) return;
    final s = context.words;
    try {
      await reminderChannel.invokeMethod<void>('sync', alarmRows(s, latest!));
      if (restore && mounted) {
        await reminderChannel.invokeMethod<void>('restore');
      }
    } on PlatformException {
      error();
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (Platform.isAndroid) {
      final locale = Localizations.localeOf(context);
      if (locale != alarmLocale) {
        alarmLocale = locale;
        sync();
      }
    }
  }

  @override
  void dispose() {
    if (Platform.isAndroid) reminderChannel.setMethodCallHandler(null);
    lifecycle?.dispose();
    stream?.cancel();
    panelDelay?.cancel();
    panelChanges?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (widgetInstalled) {
      final day = ref.watch(todayProvider).asData?.value;
      if (day != null) {
        final provider = tasksInViewProvider((
          query: dayQuery(day),
          sort: TaskSort.newest,
        ));
        final rows = ref.watch(provider).asData?.value;
        if (rows != null) {
          final snapshot = (day, context.words.localeName, rows);
          if (lastPanel == snapshot) return widget.child;
          lastPanel = snapshot;
          final panel = dayPanel(day, context.words, rows);
          WidgetsBinding.instance.addPostFrameCallback((_) async {
            if (!mounted || lastPanel != snapshot) return;
            try {
              await reminderChannel.invokeMethod<void>('dayPanel', panel);
            } on PlatformException {
              if (lastPanel == snapshot) lastPanel = null;
            }
          });
        }
      }
    }
    return widget.child;
  }
}
