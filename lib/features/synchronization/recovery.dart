import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:svoido/app/providers.dart';
import 'package:svoido/core/storage/database.dart';
import 'package:svoido/features/tasks/local_tasks.dart';
import 'package:svoido/features/tasks/steps.dart';
import 'package:svoido/features/tasks/task.dart';
import 'package:uuid/uuid.dart';

final recoveryProvider = Provider(
  (ref) => LocalRecovery(ref.watch(databaseProvider)),
);

class RestorePlan {
  RestorePlan._(this._source, this.lists, this.tasks, this.steps);
  final String _source;
  final List<TaskList> lists;
  final List<Task> tasks;
  final List<TaskStep> steps;
  bool get empty => tasks.isEmpty && lists.isEmpty;
  bool get restored => jsonDecode(_source)['recoveryGroup'] != null;

  factory RestorePlan.parse(String source) {
    final data = jsonDecode(source) as Map<String, dynamic>;
    List<T> rows<T>(String key, T Function(Map<String, dynamic>) decode) =>
        (data[key] as List)
            .map((e) => decode(e as Map<String, dynamic>))
            .toList();
    final lists = rows('lists', TaskList.fromJson)
      ..removeWhere((l) => l.deleted);
    lists.sort((a, b) => a.position.compareTo(b.position));
    final ids = lists.map((l) => l.id).toSet();
    final tasks = rows('tasks', Task.fromJson)
      ..removeWhere(
        (t) =>
            t.deleted ||
            t.pausedCopy ||
            (t.listId != null && !ids.contains(t.listId)),
      );
    final taskIds = tasks.map((t) => t.id).toSet();
    final steps = rows('steps', TaskStep.fromJson)
      ..removeWhere((s) => s.deleted || !taskIds.contains(s.taskId));
    steps.sort((a, b) => a.position.compareTo(b.position));
    return RestorePlan._(source, lists, tasks, steps);
  }
}

class LocalRecovery {
  LocalRecovery(this.db);
  final WorkspaceDatabase db;

  Future<RestorePlan?> preview() async {
    final link = await db.select(db.diskLink).getSingleOrNull();
    return link == null ? null : RestorePlan.parse(link.backup);
  }

  // Create new IDs instead of rewinding the journal or replacing live rows.
  Future<void> restore(RestorePlan plan, String groupName, String inbox) =>
      db.transaction(() async {
        final link = await db.select(db.diskLink).getSingle();
        if (link.backup != plan._source || plan.empty || plan.restored) {
          throw StateError('stale backup');
        }
        final repo = LocalTasks(db);
        final steps = StepsRepository(db);
        final group = await repo.createGroup(groupName);
        final lists = <String?, String>{};
        for (final l in plan.lists) {
          lists[l.id] = await repo.createList(l.name, l.symbol, group);
        }
        if (plan.tasks.any((t) => t.listId == null)) {
          lists[null] = await repo.createList(inbox, '', group);
        }
        final ids = <String, String>{};
        const uuid = Uuid();
        for (final t in plan.tasks) {
          final id = ids[t.id] = uuid.v4();
          await repo.createTask(
            id,
            TaskDraft(
              title: t.title,
              note: t.note,
              important: t.important,
              listId: lists[t.listId]!,
              dueDay: t.dueDay,
            ),
          );
          if (t.completed) await repo.setCompleted(id, true);
        }
        for (final s in plan.steps) {
          final id = uuid.v4();
          await steps.add(id, ids[s.taskId]!, s.title);
          if (s.completed) await steps.complete(id, true);
        }
        final data = jsonDecode(link.backup) as Map<String, dynamic>;
        data['recoveryGroup'] = group;
        await db
            .update(db.diskLink)
            .write(DiskLinkCompanion(backup: Value(jsonEncode(data))));
      });
}
