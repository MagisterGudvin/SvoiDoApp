import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:svoido/core/storage/database.dart';
import 'package:svoido/core/storage/open.dart';
import 'package:svoido/features/profile/local_profiles.dart';
import 'package:svoido/features/profile/profile.dart';
import 'package:svoido/features/tasks/local_tasks.dart';
import 'package:svoido/features/tasks/task.dart';

final databaseProvider = Provider<WorkspaceDatabase>((ref) {
  final db = openLocalWorkspace();
  ref.onDispose(db.close);
  return db;
});
final profilesProvider = Provider<ProfileRepository>(
  (ref) => LocalProfiles(ref.watch(databaseProvider)),
);
final tasksProvider = Provider<TaskRepository>(
  (ref) => LocalTasks(ref.watch(databaseProvider)),
);
final profileProvider = StreamProvider(
  (ref) => ref.watch(profilesProvider).watch(),
);
final listsProvider = StreamProvider(
  (ref) => ref.watch(tasksProvider).watchLists(),
);
final deletedListsProvider = StreamProvider.autoDispose(
  (ref) => ref.watch(tasksProvider).watchLists(deleted: true),
);
final groupsProvider = StreamProvider(
  (ref) => ref.watch(tasksProvider).watchGroups(),
);
final tasksInViewProvider = StreamProvider.autoDispose
    .family<List<TaskItem>, ({TaskQuery query, TaskSort sort})>(
      (ref, q) => ref
          .watch(tasksProvider)
          .watchTasks(q.query, sort: q.sort, includeNotes: false),
    );
final taskProvider = StreamProvider.autoDispose.family<TaskItem?, String>(
  (ref, id) => ref.watch(tasksProvider).watchTask(id),
);
final countsProvider = StreamProvider.autoDispose
    .family<Map<String, int>, String>(
      (ref, day) => ref.watch(tasksProvider).watchCounts(day),
    );

final localClockProvider = Provider<DateTime Function()>((ref) => DateTime.now);

/// Re-read the local calendar both at midnight and after suspension/time-zone changes.
final _localTime = StreamProvider<DateTime>((ref) {
  final clock = ref.watch(localClockProvider);
  final controller = StreamController<DateTime>();
  Timer? timer;
  void publish() {
    final now = clock();
    controller.add(now);
    timer?.cancel();
    final nextHour = DateTime(now.year, now.month, now.day, now.hour + 1);
    // Android may change the clock or time zone without pausing the app.
    final remaining = nextHour.difference(now);
    const interval = Duration(minutes: 1);
    timer = Timer(
      remaining > Duration.zero && remaining < interval ? remaining : interval,
      publish,
    );
  }

  final listener = AppLifecycleListener(
    onResume: publish,
    onHide: () => timer?.cancel(),
    onShow: publish,
  );
  ref.onDispose(() {
    listener.dispose();
    timer?.cancel();
    controller.close();
  });
  publish();
  return controller.stream.distinct();
});

// Keep one lifecycle listener and timer. Only notify lists when the date changes.
final todayProvider = Provider(
  (ref) => ref.watch(_localTime).whenData(calendarDay),
);

enum ReviewPeriod { morning, evening }

final reviewPeriodProvider = Provider((ref) {
  final hour = ref.watch(_localTime).asData?.value.hour;
  if (hour == null || hour < 5) return null;
  if (hour < 12) return ReviewPeriod.morning;
  return hour >= 18 ? ReviewPeriod.evening : null;
});
