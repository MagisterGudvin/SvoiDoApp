import 'package:drift/drift.dart';
import 'package:flutter/foundation.dart' show listEquals, mapEquals;
import 'package:svoido/core/storage/database.dart';
import 'package:svoido/features/tasks/recurrence.dart';
import 'package:svoido/features/tasks/steps.dart';
import 'package:svoido/features/tasks/task.dart';
import 'package:uuid/uuid.dart';

class LocalTasks implements TaskRepository {
  LocalTasks(this.db, {this.clock = DateTime.now});
  final DateTime Function() clock;
  final WorkspaceDatabase db;

  static TaskItem _item(Task row) => TaskItem(
    id: row.id,
    draft: TaskDraft(
      title: row.title,
      note: row.note,
      reminder: row.reminder,
      recurrence: row.recurrence,
      listId: row.listId,
      important: row.important,
      dueDay: row.dueDay,
      myDay: row.myDay,
    ),
    completed: row.completed,
    deleted: row.deleted,
    created: DateTime.fromMillisecondsSinceEpoch(row.createdAt),
  );

  @override
  Stream<List<TaskItem>> watchReminders() => _inVisibleLists(
    db.select(db.tasks)..where(
      (t) => t.reminder.isNotNull() & t.completed.not() & t.deleted.not(),
    ),
  ).watch().distinct(listEquals).map((rows) => rows.map(_item).toList());

  @override
  Stream<List<TaskItem>> watchTasks(
    TaskQuery query, {
    TaskSort sort = TaskSort.newest,
  }) {
    final select = db.select(db.tasks);
    select.where((t) => t.deleted.equals(query.scope == TaskScope.trash));
    switch (query.scope) {
      case TaskScope.inbox:
        select.where((t) => t.listId.isNull());
      case TaskScope.list:
        select.where((t) => t.listId.equals(query.listId!));
      case TaskScope.important:
        select.where((t) => t.important.equals(true));
      case TaskScope.planned:
        select.where((t) => t.dueDay.isNotNull());
      case TaskScope.day:
        select.where((t) => t.myDay.equals(query.today));
      case TaskScope.done:
        select.where((t) => t.completed.equals(true));
      case TaskScope.search:
        final phrase = query.phrase.trim().toLowerCase();
        if (phrase.isEmpty) return Stream.value(const []);
        Expression<bool> matches(Expression<String> text) =>
            FunctionCallExpression<int>('instr', [
              FunctionCallExpression<String>('svoido_fold', [text]),
              Variable<String>(phrase),
            ]).isBiggerThanValue(0);
        final steps = db.taskSteps;
        final parents = db.selectOnly(steps)
          ..addColumns([steps.taskId])
          ..where(steps.deleted.not() & matches(steps.title));
        select.where(
          (t) =>
              matches(t.title + const Constant(' ') + t.note) |
              t.id.isInQuery(parents),
        );
      case TaskScope.all:
      case TaskScope.trash:
        break;
    }
    if (sort == TaskSort.suggestions) {
      select.where(
        (t) =>
            t.completed.not() &
            (t.myDay.isNull() | t.myDay.equals(query.today).not()),
      );
    }
    select.orderBy([
      (t) => OrderingTerm.asc(t.completed),
      if (sort == TaskSort.suggestions) ...[
        (t) => OrderingTerm.desc(
          t.dueDay.isNotNull() & t.dueDay.isSmallerOrEqualValue(query.today),
        ),
        (t) => OrderingTerm.asc(t.dueDay.isNull()),
        (t) => OrderingTerm.asc(t.dueDay),
        (t) => OrderingTerm.desc(t.important),
        (t) => OrderingTerm.desc(t.myDay),
      ],
      if (sort == TaskSort.important) (t) => OrderingTerm.desc(t.important),
      if (sort == TaskSort.day) (t) => OrderingTerm.desc(t.myDay),
      if (sort == TaskSort.title)
        (t) => OrderingTerm.asc(
          FunctionCallExpression<String>('svoido_fold', [t.title]),
        ),
      if (sort == TaskSort.due) ...[
        (t) => OrderingTerm.asc(t.dueDay.isNull()),
        (t) => OrderingTerm.asc(t.dueDay),
      ],
      if (sort == TaskSort.manual) (t) => OrderingTerm.asc(t.position),
      (t) => OrderingTerm.desc(t.createdAt),
      if (sort != TaskSort.manual) (t) => OrderingTerm.asc(t.position),
      (t) => OrderingTerm.asc(t.id),
    ]);
    select.limit(query.limit);
    return _inVisibleLists(select)
        .watch()
        .distinct(listEquals)
        .map((rows) => rows.map(_item).toList(growable: false));
  }

  Selectable<Task> _inVisibleLists(SimpleSelectStatement<Tasks, Task> select) {
    select.where((t) => t.pausedCopy.not());
    final lists = db.taskLists;
    final query = select.join([
      leftOuterJoin(
        lists,
        lists.id.equalsExp(db.tasks.listId),
        useColumns: false,
      ),
    ])..where(db.tasks.listId.isNull() | lists.deleted.equals(false));
    return query.map((row) => row.readTable(db.tasks));
  }

  @override
  Stream<TaskItem?> watchTask(String id) =>
      _inVisibleLists(db.select(db.tasks)..where((t) => t.id.equals(id)))
          .watchSingleOrNull()
          .distinct()
          .map((t) => t == null ? null : _item(t));

  @override
  Stream<List<PersonalList>> watchLists({bool deleted = false}) =>
      _orderedLists(deleted)
          .watch()
          .distinct(listEquals)
          .map(
            (rows) => [
              for (final l in rows)
                (id: l.id, name: l.name, symbol: l.symbol, groupId: l.groupId),
            ],
          );

  SimpleSelectStatement<TaskLists, TaskList> _orderedLists(bool deleted) =>
      (db.select(db.taskLists)
        ..where((l) => l.deleted.equals(deleted))
        ..orderBy([
          (l) => OrderingTerm.asc(l.position),
          (l) => OrderingTerm.asc(l.name),
          (l) => OrderingTerm.asc(l.id),
        ]));

  @override
  Stream<List<ListGroupItem>> watchGroups() =>
      (db.select(db.listGroups)
            ..where((g) => g.deleted.equals(false))
            ..orderBy([
              (g) => OrderingTerm.asc(g.position),
              (g) => OrderingTerm.asc(g.name),
              (g) => OrderingTerm.asc(g.id),
            ]))
          .watch()
          .distinct(listEquals)
          .map((rows) => [for (final g in rows) (id: g.id, name: g.name)]);

  @override
  Stream<Map<String, int>> watchCounts(String today) => db
      .customSelect(
        """SELECT list_id,
       COUNT(*) FILTER (WHERE NOT deleted AND NOT completed) AS active,
       COUNT(*) FILTER (WHERE NOT deleted AND NOT completed AND important) AS important,
       COUNT(*) FILTER (WHERE NOT deleted AND NOT completed AND my_day = ?) AS day,
       COUNT(*) FILTER (WHERE NOT deleted AND NOT completed AND due_day IS NOT NULL) AS planned,
       COUNT(*) FILTER (WHERE NOT deleted AND completed) AS done,
       COUNT(*) FILTER (WHERE deleted) AS trash
       FROM tasks WHERE NOT paused_copy
       GROUP BY list_id
       HAVING list_id IS NULL OR list_id IN (SELECT id FROM task_lists WHERE NOT deleted)
       UNION ALL SELECT NULL, 0, 0, 0, 0, 0, COUNT(*) FROM task_lists WHERE deleted""",
        variables: [Variable(today)],
        readsFrom: {db.tasks, db.taskLists},
      )
      .watch()
      .map((groups) {
        final counts = <String, int>{};
        for (final group in groups) {
          final active = group.read<int>('active');
          final listKey = group.readNullable<String>('list_id') ?? 'inbox';
          counts[listKey] = (counts[listKey] ?? 0) + active;
          counts['all'] = (counts['all'] ?? 0) + active;
          for (final key in ['important', 'day', 'planned', 'done', 'trash']) {
            counts[key] = (counts[key] ?? 0) + group.read<int>(key);
          }
        }
        return counts;
      })
      .distinct(mapEquals);

  String? _checkedDate(String? day) {
    if (day == null) return null;
    final parsed = DateTime.tryParse(day);
    if (parsed == null || calendarDay(parsed) != day) {
      throw const FormatException('calendarDay');
    }
    return day;
  }

  Map<String, Object?> _fields(TaskDraft draft) => {
    'title': checkedName(draft.title, 500),
    'note': draft.note,
    'listId': draft.listId,
    'important': draft.important,
    'dueDay': _checkedDate(draft.dueDay),
    'myDay': _checkedDate(draft.myDay),
    'reminder': draft.reminder,
    'recurrence': draft.recurrence,
  };

  @override
  Future<TaskDraft?> readDraft(String scope) async {
    final row = await (db.select(
      db.quickDrafts,
    )..where((d) => d.scope.equals(scope))).getSingleOrNull();
    if (row == null) return null;
    return TaskDraft(
      title: row.title,
      note: row.note,
      reminder: row.reminder,
      recurrence: row.recurrence,
      listId: row.listId,
      important: row.important,
      dueDay: row.dueDay,
      myDay: row.inMyDay ? calendarDay(DateTime.now()) : null,
    );
  }

  @override
  Future<void> saveDraft(String scope, TaskDraft? draft) async {
    if (draft == null) {
      await (db.delete(
        db.quickDrafts,
      )..where((d) => d.scope.equals(scope))).go();
      return;
    }
    await db
        .into(db.quickDrafts)
        .insertOnConflictUpdate(
          QuickDraft(
            scope: scope,
            title: draft.title,
            note: draft.note,
            reminder: draft.reminder,
            recurrence: draft.recurrence,
            listId: draft.listId,
            important: draft.important,
            dueDay: draft.dueDay,
            inMyDay: draft.myDay != null,
          ),
        );
  }

  @override
  Future<void> submitDraft(String scope, String id, TaskDraft draft) =>
      db.transaction(() async {
        await _insertTask(id, draft);
        await saveDraft(scope, null);
      });

  @override
  Future<void> createTask(String id, TaskDraft draft) =>
      db.transaction(() => _insertTask(id, draft));

  // All callers own the transaction, including draft submission and recurrence.
  Future<void> _insertTask(
    String id,
    TaskDraft draft, {
    int? batchTime,
    int position = 0,
  }) async {
    final existing = await (db.select(
      db.tasks,
    )..where((t) => t.id.equals(id))).getSingleOrNull();
    if (existing != null) {
      final current = _fields(_item(existing).draft);
      if (existing.deleted ||
          existing.pausedCopy ||
          _fields(draft).entries.any((e) => current[e.key] != e.value)) {
        throw TaskConflict();
      }
      return;
    }
    final created = batchTime ?? DateTime.now().millisecondsSinceEpoch;
    final fields = _fields(draft);
    await _requireVisibleList(draft.listId);
    await db.recordChange(
      entityType: 'task',
      entityId: id,
      fields: {
        ...fields,
        'createdAt': created,
        'completed': false,
        if (batchTime != null) 'position': position,
      },
      write: () => db
          .into(db.tasks)
          .insert(
            TasksCompanion.insert(
              id: id,
              title: fields['title']! as String,
              createdAt: created,
              position: Value(position),
              note: Value(draft.note),
              reminder: Value(draft.reminder),
              recurrence: Value(draft.recurrence),
              important: Value(draft.important),
              listId: Value(draft.listId),
              dueDay: Value(draft.dueDay),
              myDay: Value(draft.myDay),
            ),
          ),
    );
  }

  @override
  Future<void> editTask(String id, TaskDraft original, TaskDraft draft) =>
      db.transaction(() async {
        final baseline = _fields(original);
        final changes = _fields(draft)..removeWhere((k, v) => v == baseline[k]);
        if (changes.isEmpty) return;
        final row = await _inVisibleLists(
          db.select(db.tasks)..where((t) => t.id.equals(id) & t.deleted.not()),
        ).getSingleOrNull();
        if (row == null) throw TaskConflict();
        final current = _fields(_item(row).draft);
        changes.removeWhere((k, v) => current[k] == v);
        if (changes.isEmpty) return;
        if (changes.keys.any((key) => current[key] != baseline[key])) {
          throw TaskConflict();
        }
        if (changes.containsKey('listId')) {
          await _requireVisibleList(draft.listId);
        }
        await _writeTask(
          id,
          changes,
          TasksCompanion(
            title: changes.containsKey('title')
                ? Value(draft.title.trim())
                : const Value.absent(),
            note: changes.containsKey('note')
                ? Value(draft.note)
                : const Value.absent(),
            important: changes.containsKey('important')
                ? Value(draft.important)
                : const Value.absent(),
            listId: changes.containsKey('listId')
                ? Value(draft.listId)
                : const Value.absent(),
            dueDay: changes.containsKey('dueDay')
                ? Value(draft.dueDay)
                : const Value.absent(),
            reminder: changes.containsKey('reminder')
                ? Value(draft.reminder)
                : const Value.absent(),
            recurrence: changes.containsKey('recurrence')
                ? Value(draft.recurrence)
                : const Value.absent(),
            myDay: changes.containsKey('myDay')
                ? Value(draft.myDay)
                : const Value.absent(),
          ),
        );
      });

  Future<void> _writeTask(
    String id,
    Map<String, Object?> patch,
    TasksCompanion values,
  ) => db.recordChange(
    entityType: 'task',
    entityId: id,
    fields: patch,
    write: () async {
      final count = await (db.update(
        db.tasks,
      )..where((t) => t.id.equals(id))).write(values);
      if (count != 1) throw StateError('task_missing');
    },
  );

  @override
  Future<void> setCompleted(String id, bool value) => db.transaction(() async {
    final row = await _inVisibleLists(
      db.select(db.tasks)..where((t) => t.id.equals(id) & t.deleted.not()),
    ).getSingle();
    if (row.completed == value) return;
    await _writeTask(id, {
      'completed': value,
    }, TasksCompanion(completed: Value(value)));
    if (row.recurrence == null) return;
    final childId = successorId(id);
    final child = await (db.select(
      db.tasks,
    )..where((t) => t.id.equals(childId))).getSingleOrNull();
    if (child != null) {
      // A reopened occurrence keeps its successor's edits, but suspends it.
      if (!child.completed && !child.deleted && child.pausedCopy == value) {
        await _writeTask(childId, {
          'pausedCopy': !value,
        }, TasksCompanion(pausedCopy: Value(!value)));
      }
      return;
    }
    if (!value) return;
    await _insertTask(childId, nextOccurrence(_item(row).draft, clock()));
    final steps = StepsRepository(db);
    final source =
        await (db.select(db.taskSteps)
              ..where((s) => s.taskId.equals(id) & s.deleted.not())
              ..orderBy([(s) => OrderingTerm.asc(s.position)]))
            .get();
    for (final step in source) {
      await steps.add(successorId('$childId/${step.id}'), childId, step.title);
    }
  });

  @override
  Future<void> setImportant(String id, bool value) => _writeTask(id, {
    'important': value,
  }, TasksCompanion(important: Value(value)));
  @override
  Future<UndoDelete> trashTasks(Set<String> ids) {
    final snapshot = Set<String>.unmodifiable(ids);
    return db.reversibleDelete(
      'task',
      snapshot,
      (deleted) =>
          applyTasks(snapshot, deleted ? TaskAction.trash : TaskAction.restore),
    );
  }

  @override
  Future<UndoDelete> trashList(String id) => db.reversibleDelete('list', {
    id,
  }, (deleted) => setListDeleted(id, deleted, requireChange: true));

  @override
  Future<void> setDeleted(String id, bool value) =>
      _writeTask(id, {'deleted': value}, TasksCompanion(deleted: Value(value)));

  @override
  Future<void> applyTasks(
    Set<String> ids,
    TaskAction action, {
    String? today,
  }) => db.transaction(() async {
    for (final id in ids) {
      final task = await _inVisibleLists(
        db.select(db.tasks)..where((t) => t.id.equals(id)),
      ).getSingleOrNull();
      if (task == null || task.deleted != (action == TaskAction.restore)) {
        throw StateError('task_unavailable');
      }
      switch (action) {
        case TaskAction.complete:
        case TaskAction.reopen:
          final value = action == TaskAction.complete;
          if (task.completed != value) await setCompleted(id, value);
        case TaskAction.important:
        case TaskAction.unmark:
          final value = action == TaskAction.important;
          if (task.important != value) await setImportant(id, value);
        case TaskAction.today:
          if (today == null) throw ArgumentError.notNull('today');
          if (task.myDay != today) {
            await _writeTask(id, {
              'myDay': _checkedDate(today),
            }, TasksCompanion(myDay: Value(today)));
          }
        case TaskAction.trash:
        case TaskAction.restore:
          await setDeleted(id, action == TaskAction.trash);
      }
    }
  });

  @override
  Future<void> moveTask(
    String id, {
    required bool up,
  }) => db.transaction(() async {
    final task = await _inVisibleLists(
      db.select(db.tasks)
        ..where((t) => t.id.equals(id) & t.deleted.not() & t.completed.not()),
    ).getSingle();
    final list = task.listId;
    final items =
        await (db.select(db.tasks)
              ..where(
                (t) =>
                    t.deleted.not() &
                    t.pausedCopy.not() &
                    t.completed.not() &
                    (list == null ? t.listId.isNull() : t.listId.equals(list)),
              )
              ..orderBy([
                (t) => OrderingTerm.asc(t.position),
                (t) => OrderingTerm.desc(t.createdAt),
                (t) => OrderingTerm.asc(t.id),
              ]))
            .get();
    final index = items.indexWhere((t) => t.id == id);
    final target = index + (up ? -1 : 1);
    if (target < 0 || target >= items.length) return;
    items.insert(target, items.removeAt(index));
    for (final (i, row) in items.indexed) {
      if (row.position != i) {
        await _writeTask(row.id, {
          'position': i,
        }, TasksCompanion(position: Value(i)));
      }
    }
  });

  @override
  Future<void> moveList(String id, {required bool up}) =>
      db.transaction(() async {
        final visible = await _orderedLists(false).get();
        final group = visible.firstWhere((l) => l.id == id).groupId;
        final items = visible.where((l) => l.groupId == group).toList();
        final index = items.indexWhere((l) => l.id == id);
        final target = index + (up ? -1 : 1);
        if (target < 0 || target >= items.length) return;
        items.insert(target, items.removeAt(index));

        for (final (i, item) in items.indexed) {
          if (item.position == i) continue;
          await db.recordChange(
            entityType: 'list',
            entityId: item.id,
            fields: {'position': i},
            write: () =>
                (db.update(db.taskLists)..where((l) => l.id.equals(item.id)))
                    .write(TaskListsCompanion(position: Value(i))),
          );
        }
      });

  @override
  Future<void> setListDeleted(
    String id,
    bool deleted, {
    bool requireChange = false,
  }) => db.transaction(() async {
    final list = await (db.select(
      db.taskLists,
    )..where((l) => l.id.equals(id))).getSingle();
    if (list.deleted == deleted) {
      if (requireChange) throw StateError('list_unchanged');
      return;
    }
    await db.recordChange(
      entityType: 'list',
      entityId: id,
      fields: {'deleted': deleted},
      write: () => (db.update(db.taskLists)..where((l) => l.id.equals(id)))
          .write(TaskListsCompanion(deleted: Value(deleted))),
    );
  });

  Future<void> _requireVisibleList(String? id) async {
    if (id == null) return;
    final deleted = await (db.select(
      db.taskLists,
    )..where((l) => l.id.equals(id) & l.deleted)).getSingleOrNull();
    if (deleted != null) throw StateError('list_deleted');
  }

  @override
  Future<String> createList(
    String name,
    String symbol,
    String? groupId, {
    List<String> initialTasks = const [],
  }) => db.transaction(() async {
    final title = checkedName(name, 160);
    final id = const Uuid().v4();
    final maxPosition = db.taskLists.position.max();
    final last = await (db.selectOnly(
      db.taskLists,
    )..addColumns([maxPosition])).getSingle();
    final position = (last.read(maxPosition) ?? -1) + 1;
    await db.recordChange(
      entityType: 'list',
      entityId: id,
      fields: {
        'name': title,
        'symbol': symbol,
        'groupId': groupId,
        'position': position,
      },
      write: () => db
          .into(db.taskLists)
          .insert(
            TaskListsCompanion.insert(
              id: id,
              name: title,
              position: Value(position),
              symbol: Value(symbol),
              groupId: Value(groupId),
            ),
          ),
    );
    final batchTime = DateTime.now().millisecondsSinceEpoch;
    for (final (index, task) in initialTasks.indexed) {
      await _insertTask(
        const Uuid().v4(),
        TaskDraft(title: task, listId: id),
        batchTime: batchTime,
        position: index,
      );
    }
    return id;
  });

  @override
  Future<void> updateList(
    PersonalList original,
    String name,
    String symbol,
    String? groupId,
  ) async {
    final title = checkedName(name, 160);
    final changes = <String, Object?>{
      if (title != original.name) 'name': title,
      if (symbol != original.symbol) 'symbol': symbol,
      if (groupId != original.groupId) 'groupId': groupId,
    };
    if (changes.isEmpty) return;
    await db.recordChange(
      entityType: 'list',
      entityId: original.id,
      fields: changes,
      write: () async {
        final count =
            await (db.update(db.taskLists)..where(
                  (l) => l.id.equals(original.id) & l.deleted.equals(false),
                ))
                .write(
                  TaskListsCompanion(
                    name: changes.containsKey('name')
                        ? Value(title)
                        : const Value.absent(),
                    symbol: changes.containsKey('symbol')
                        ? Value(symbol)
                        : const Value.absent(),
                    groupId: changes.containsKey('groupId')
                        ? Value(groupId)
                        : const Value.absent(),
                  ),
                );
        if (count != 1) throw StateError('list_missing');
      },
    );
  }

  @override
  Future<void> renameGroup(String id, String name) async {
    final title = checkedName(name, 160);
    await db.recordChange(
      entityType: 'group',
      entityId: id,
      fields: {'name': title},
      write: () async {
        final count =
            await (db.update(db.listGroups)
                  ..where((g) => g.id.equals(id) & g.deleted.equals(false)))
                .write(ListGroupsCompanion(name: Value(title)));
        if (count != 1) throw StateError('group_missing');
      },
    );
  }

  @override
  Future<String> createGroup(String name) async {
    final title = checkedName(name, 160);
    final id = const Uuid().v4();
    await db.recordChange(
      entityType: 'group',
      entityId: id,
      fields: {'name': title},
      write: () => db
          .into(db.listGroups)
          .insert(ListGroupsCompanion.insert(id: id, name: title)),
    );
    return id;
  }
}
