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
    .family<List<TaskItem>, TaskQuery>(
      (ref, q) => ref.watch(tasksProvider).watchTasks(q),
    );
final taskProvider = StreamProvider.autoDispose.family<TaskItem?, String>(
  (ref, id) => ref.watch(tasksProvider).watchTask(id),
);
final countsProvider = StreamProvider.autoDispose
    .family<Map<String, int>, String>(
      (ref, day) => ref.watch(tasksProvider).watchCounts(day),
    );

/// Re-read the local calendar both at midnight and after suspension/time-zone changes.
final todayProvider = StreamProvider<String>((ref) {
  final controller = StreamController<String>();
  Timer? timer;
  void publish() {
    final now = DateTime.now();
    controller.add(calendarDay(now));
    timer?.cancel();
    final midnight = DateTime(now.year, now.month, now.day + 1);
    timer = Timer(midnight.difference(now), publish);
  }

  final listener = AppLifecycleListener(onResume: publish);
  ref.onDispose(() {
    listener.dispose();
    timer?.cancel();
    controller.close();
  });
  publish();
  return controller.stream.distinct();
});
