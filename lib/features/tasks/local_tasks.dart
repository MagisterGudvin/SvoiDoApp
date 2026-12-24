import 'dart:convert';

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

  Expression<bool> _hasAlarm(Tasks t) =>
      t.reminder.isNotNull() & t.completed.not() & t.deleted.not();

  @override
  Stream<List<TaskItem>> watchReminders() =>
      _inVisibleLists(db.select(db.tasks)..where(_hasAlarm))
          .watch()
          .distinct(listEquals)
          .map((rows) => rows.map(_item).toList());

  @override
  Stream<List<AlarmEntry>> watchAlarmSchedule() {
    // Note edits and star toggles
    // should neither copy notes out of SQLite nor resend the schedule.
    final t = db.tasks;
    final timers = db.taskTimers;
    return (db.selectOnly(t)
          ..join([
            leftOuterJoin(
              timers,
              timers.taskId.equalsExp(t.id),
              useColumns: false,
            ),
          ])
          ..addColumns([t.id, t.title, t.reminder, timers.minutes])
          ..where(_hasAlarm(t) & _visible(t)))
        .map(
          (row) => (
            id: row.read(t.id)!,
            title: row.read(t.title)!,
            time: row.read(t.reminder)!,
            minutes: row.read(timers.minutes),
          ),
        )
        .watch()
        .distinct(listEquals);
  }

  // Only literal characters are admitted. Punctuation, wildcards, other
  // alphabets and long queries retain the original substring semantics.
  static final _simplePhrase = RegExp(r'^[а-яёa-z0-9 ]{1,64}$');
  static String? _searchPattern(String phrase) {
    if (!_simplePhrase.hasMatch(phrase)) return null;
    final glob = StringBuffer('*');
    for (final c in phrase.split('')) {
      final upper = c.toUpperCase();
      // Dart also lowercases dotted capital I and the Kelvin sign to ASCII.
      final extra = switch (c) {
        'i' => 'İ',
        'k' => 'K',
        _ => '',
      };
      glob.write(c == upper ? c : '[$c$upper$extra]');
    }
    return (glob..write('*')).toString();
  }

  SimpleSelectStatement<Tasks, Task> _filtered(TaskQuery query) {
    final select = db.select(db.tasks);
    select.where((t) => t.deleted.equals(query.scope == TaskScope.trash));
    switch (query.scope) {
      case TaskScope.inbox:
        select.where((t) => t.listId.isNull());
      case TaskScope.list:
        select.where((t) => t.listId.equals(query.listId!));
      case TaskScope.important:
        select.where((t) => t.important);
      case TaskScope.planned:
        select.where((t) => t.dueDay.isNotNull());
      case TaskScope.day:
        select.where((t) => t.myDay.equals(query.today));
      case TaskScope.done:
        select.where((t) => t.completed.equals(true));
      case TaskScope.search:
        final phrase = query.phrase.trim().toLowerCase();
        if (phrase.isEmpty) return select..where((t) => const Constant(false));
        // Compile simple Russian and Latin phrases to a literal GLOB
        // once for SQLite instead of calling back into Dart for every row.
        final pattern = _searchPattern(phrase);
        Expression<bool> matches(Expression<String> text) {
          final unicode = FunctionCallExpression<int>('instr', [
            FunctionCallExpression<String>('svoido_fold', [text]),
            Variable<String>(phrase),
          ]).isBiggerThanValue(0);
          if (pattern == null) return unicode;
          // GLOB stops at a NUL in imported notes. Keep the Unicode path there.
          final hasNull = FunctionCallExpression<int>('instr', [
            text,
            const CustomExpression<String>('char(0)'),
          ]).isBiggerThanValue(0);
          return CaseWhenExpression<bool>(
            cases: [CaseWhen(hasNull, then: unicode)],
            orElse: FunctionCallExpression<int>('glob', [
              Variable(pattern),
              text,
            ]).equals(1),
          );
        }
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
    return select;
  }

  @override
  Future<T> withSelection<T>(
    Set<String> ids,
    TaskQuery query,
    Future<T> Function() action, {
    bool onlyOpen = false,
  }) => db.transaction(() async {
    final rows = _filtered(query)
      ..where(_visible)
      ..where((t) => t.id.isIn(ids));
    if (onlyOpen) rows.where((t) => t.completed.not());
    if ((await _cards(rows).get()).length != ids.length) throw TaskConflict();
    return action();
  });

  @override
  Stream<List<TaskItem>> watchTasks(
    TaskQuery query, {
    TaskSort sort = TaskSort.newest,
    bool includeNotes = true,
  }) {
    final select = _filtered(query);
    if (sort == TaskSort.suggestions) {
      final current = DateTime.parse(query.today);
      final tomorrow = calendarDay(
        DateTime(current.year, current.month, current.day + 1),
      );
      final end = '${query.today}T23:59';
      select.where(
        (t) =>
            t.completed.not() &
            (t.myDay.isNull() | t.myDay.isSmallerThanValue(query.today)) &
            ((t.dueDay.isNull() | t.dueDay.isSmallerOrEqualValue(tomorrow)) |
                (t.reminder.isNotNull() &
                    t.reminder.isSmallerOrEqualValue(end))) &
            (t.dueDay.isNotNull() |
                t.reminder.isNull() |
                t.reminder.isSmallerOrEqualValue(end)),
      );
    }
    select.orderBy([
      (t) => OrderingTerm.asc(t.completed),
      if (sort == TaskSort.suggestions) ...[
        (t) => OrderingTerm.desc(
          t.dueDay.isNotNull() & t.dueDay.isSmallerOrEqualValue(query.today),
        ),
        (t) => OrderingTerm.desc(
          t.reminder.isNotNull() &
              t.reminder.isSmallerOrEqualValue('${query.today}T23:59'),
        ),
        (t) => OrderingTerm.desc(t.important),
        (t) => OrderingTerm.asc(t.dueDay.isNull()),
        (t) => OrderingTerm.asc(t.dueDay),
        (t) => OrderingTerm.desc(t.myDay),
        (t) => OrderingTerm.desc(t.recurrence.isNotNull()),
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
    select.where(_visible);
    final rows = includeNotes ? select : _cards(select);
    return rows
        .watch()
        .distinct(listEquals)
        .map((rows) => rows.map(_item).toList(growable: false));
  }

  // Keep search (including note matching), sorting and paging in one
  // Drift query. SQLite projects the card fields before the results cross
  // the isolate boundary. The editor always loads a complete task.
  Selectable<Task> _cards(SimpleSelectStatement<Tasks, Task> select) {
    final sql = GenerationContext.fromDb(db);
    select.writeInto(sql);
    return db
        .customSelect(
          """SELECT id, list_id, title, '' AS note, important, completed, deleted,
                reminder, recurrence, due_day, my_day, paused_copy, created_at, position
         FROM (${sql.sql})""",
          variables: sql.introducedVariables,
          readsFrom: sql.watchedTables.toSet(),
        )
        .map((row) => db.tasks.map(row.data));
  }

  Selectable<Task> _inVisibleLists(SimpleSelectStatement<Tasks, Task> select) =>
      select..where(_visible);

  Expression<bool> _visible(Tasks t) {
    // A correlated existence check lets Drift decode one table directly.
    final lists = db.taskLists;
    final visibleList = db.selectOnly(lists)
      ..addColumns([lists.id])
      ..where(lists.id.equalsExp(t.listId) & lists.deleted.not());
    return t.pausedCopy.not() & (t.listId.isNull() | existsQuery(visibleList));
  }

  @override
  Stream<TaskItem?> watchTask(String id) =>
      _inVisibleLists(db.select(db.tasks)..where((t) => t.id.equals(id)))
          .watchSingleOrNull()
          .distinct()
          .map((t) => t == null ? null : _item(t));

  @override
  Future<bool> hasList(String id) async =>
      (await (db.select(
        db.taskLists,
      )..where((l) => l.id.equals(id) & l.deleted.not())).getSingleOrNull()) !=
      null;

  @override
  Stream<List<PersonalList>> watchLists({bool deleted = false}) =>
      _orderedLists(deleted).watch().distinct(listEquals).map(_personalLists);

  List<PersonalList> _personalLists(List<TaskList> rows) => [
    for (final l in rows)
      (id: l.id, name: l.name, symbol: l.symbol, groupId: l.groupId),
  ];

  @override
  Future<List<PersonalList>> readLists() async =>
      _personalLists(await _orderedLists(false).get());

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
  Future<UndoDelete> createBatch(
    List<TaskDraft> tasks,
    List<String> steps,
  ) async {
    if (tasks.isEmpty ||
        tasks.length > 500 ||
        steps.length > 499 ||
        (steps.isNotEmpty && tasks.length != 1)) {
      throw const FormatException('batch');
    }
    final ids = <String>{};
    final time = clock().millisecondsSinceEpoch;
    final drafts = List<TaskDraft>.unmodifiable(tasks);
    final children = {
      for (final title in steps) const Uuid().v4(): title.trim(),
    };
    await db.transaction(() async {
      for (var i = 0; i < drafts.length; i++) {
        final id = const Uuid().v4();
        ids.add(id);
        await _insertTask(id, drafts[i], batchTime: time, position: i);
      }
      final repo = StepsRepository(db);
      for (final step in children.entries) {
        await repo.add(step.key, ids.single, step.value);
      }
    });
    return () => db.transaction(() async {
      final rows = await (db.select(
        db.tasks,
      )..where((t) => t.id.isIn(ids))).get();
      final byId = {for (final row in rows) row.id: row};
      var i = 0;
      for (final id in ids) {
        final row = byId[id];
        if (row == null ||
            row.completed ||
            row.deleted ||
            !mapEquals(_fields(_item(row).draft), _fields(drafts[i++]))) {
          throw TaskConflict();
        }
      }
      // A child edit does not touch the parent row. Validate the entire
      // batch in the same transaction, without reading attachment payloads.
      final current = await (db.select(
        db.taskSteps,
      )..where((s) => s.taskId.isIn(ids) & s.deleted.not())).get();
      if (current.length != children.length ||
          current.any((s) => s.completed || children[s.id] != s.title)) {
        throw TaskConflict();
      }
      final added =
          existsQuery(
            db.select(db.attachments)..where((a) => a.taskId.isIn(ids)),
          ) |
          existsQuery(
            db.select(db.taskTimers)..where((e) => e.taskId.isIn(ids)),
          ) |
          existsQuery(
            db.select(db.taskEstimates)..where((e) => e.taskId.isIn(ids)),
          );
      final result = await db.selectExpressions([added]).getSingle();
      if (result.read(added)!) {
        throw TaskConflict();
      }
      await applyTasks(ids, TaskAction.trash);
    });
  }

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
        await _writeTask(id, changes, _patch(draft, changes));
      });

  TasksCompanion _patch(TaskDraft draft, Map<String, Object?> changes) =>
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
      );

  // A paused successor cannot be edited in the UI. Use the journal to
  // distinguish explicit edits from automatic refreshes during reactivation.
  Future<void> _refreshSuccessor(Task parent, Task child) async {
    final history =
        await (db.select(db.syncOperations)
              ..where(
                (o) =>
                    o.entityType.equals('task') &
                    o.entityId.isIn([parent.id, child.id]),
              )
              ..orderBy([
                (o) => OrderingTerm.asc(o.clock),
                (o) => OrderingTerm.asc(o.deviceId),
              ]))
            .get();
    final edited = <String>{}, changed = <String>{};
    bool paused = false, created = false;
    for (final op in history) {
      final data = jsonDecode(op.fields) as Map<String, dynamic>;
      if (op.entityId == parent.id) {
        if (paused) changed.addAll(data.keys);
      } else {
        if (created && !data.containsKey('pausedCopy')) {
          edited.addAll(data.keys);
        }
        created = true;
        if (data['pausedCopy'] case final bool value) {
          paused = value;
          changed.clear();
        }
      }
    }
    const schedule = {'recurrence', 'dueDay', 'reminder'};
    final renew =
        changed.any(schedule.contains) && !edited.any(schedule.contains);
    final next = nextOccurrence(_item(parent).draft, clock());
    final patch = _fields(next)
      ..removeWhere(
        (k, v) => schedule.contains(k)
            ? !renew
            : !changed.contains(k) || edited.contains(k),
      );
    patch['pausedCopy'] = false;
    await _writeTask(
      child.id,
      patch,
      _patch(next, patch).copyWith(pausedCopy: const Value(false)),
    );
  }

  Future<void> _writeTask(
    String id,
    Map<String, Object?> patch,
    TasksCompanion values, {
    bool? expectedDeleted,
  }) => db.recordChange(
    entityType: 'task',
    entityId: id,
    fields: patch,
    write: () async {
      final update = db.update(db.tasks)..where((t) => t.id.equals(id));
      if (expectedDeleted != null) {
        update.where((t) => t.deleted.equals(expectedDeleted) & _visible(t));
      }
      final count = await update.write(values);
      if (count != 1) throw StateError('task_missing');
    },
  );

  // Only deliberate local transitions, never imports or journal replay.
  Future<void> _recordCompletions(Iterable<String> ids, bool done) async {
    if (ids.isEmpty) return;
    if (!done) {
      await (db.delete(
        db.localCompletions,
      )..where((t) => t.taskId.isIn(ids))).go();
      return;
    }
    final day = calendarDay(clock());
    await db.batch((b) {
      b.insertAllOnConflictUpdate(db.localCompletions, [
        for (final id in ids) LocalCompletion(taskId: id, day: day),
      ]);
    });
  }

  @override
  Future<CompletionUndo?> completeWithUndo(Set<String> ids) {
    final selected = ids.toList(growable: false);
    return db.transaction(() async {
      // Undo must leave tasks that were already complete untouched.
      final changed = <String>{};
      for (var start = 0; start < selected.length; start += 256) {
        final chunk = selected.skip(start).take(256);
        final rows =
            await (db.selectOnly(db.tasks)
                  ..addColumns([db.tasks.id])
                  ..where(db.tasks.id.isIn(chunk) & db.tasks.completed.not()))
                .get();
        final open = rows.map((r) => r.read(db.tasks.id)!).toSet();
        changed.addAll(chunk.where(open.contains));
      }
      if (changed.isEmpty) return null;
      final undo = await db.reversibleFlag(
        'task',
        changed,
        'completed',
        (value) => applyTasks(
          changed,
          value ? TaskAction.complete : TaskAction.reopen,
        ),
      );
      return (count: changed.length, undo: undo);
    });
  }

  @override
  Future<void> setCompleted(String id, bool value) => db.transaction(() async {
    final row = await _inVisibleLists(
      db.select(db.tasks)..where((t) => t.id.equals(id) & t.deleted.not()),
    ).getSingle();
    if (row.completed == value) return;
    await _writeTask(id, {
      'completed': value,
    }, TasksCompanion(completed: Value(value)));
    await _recordCompletions([id], value);
    if (row.recurrence == null) return;
    final childId = successorId(id);
    final child = await (db.select(
      db.tasks,
    )..where((t) => t.id.equals(childId))).getSingleOrNull();
    if (child != null) {
      // A reopened occurrence keeps its successor's edits, but suspends it.
      if (!child.completed && !child.deleted && child.pausedCopy == value) {
        if (value) {
          await _refreshSuccessor(row, child);
          return;
        }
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
  Future<UndoDelete> trashTasks(Set<String> ids, {TaskItem? expected}) {
    final snapshot = Set<String>.unmodifiable(ids);
    return db.reversibleDelete('task', snapshot, (deleted) async {
      if (deleted && expected != null) {
        final row = await (db.select(
          db.tasks,
        )..where((t) => t.id.equals(snapshot.single))).getSingleOrNull();
        if (row == null ||
            expected.id != row.id ||
            row.completed != expected.completed ||
            !mapEquals(_fields(_item(row).draft), _fields(expected.draft))) {
          throw TaskConflict();
        }
      }
      if (snapshot.length == 1) {
        // Validate the deletion in the UPDATE itself. A missing or hidden task
        // rolls back the counter and journal in the same transaction.
        return _writeTask(
          snapshot.single,
          {'deleted': deleted},
          TasksCompanion(deleted: Value(deleted)),
          expectedDeleted: !deleted,
        );
      }
      return applyTasks(
        snapshot,
        deleted ? TaskAction.trash : TaskAction.restore,
      );
    });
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
    final ordered = ids.toList(growable: false);
    for (var offset = 0; offset < ordered.length; offset += 256) {
      final chunk = ordered.skip(offset).take(256).toList(growable: false);
      final t = db.tasks, l = db.taskLists;
      final result =
          await (db.selectOnly(t)
                ..join([
                  leftOuterJoin(l, l.id.equalsExp(t.listId), useColumns: false),
                ])
                ..addColumns([
                  t.id,
                  t.completed,
                  t.important,
                  t.myDay,
                  t.recurrence,
                ])
                ..where(
                  t.id.isIn(chunk) &
                      t.pausedCopy.not() &
                      t.deleted.equals(action == TaskAction.restore) &
                      (t.listId.isNull() | l.deleted.equals(false)),
                ))
              .get();
      if (result.length != chunk.length) throw StateError('task_unavailable');
      final rows = {for (final row in result) row.read(t.id)!: row};
      // A recurring task may create or suspend another selected row. Process
      // such chunks in selection order, re-reading each task as before.
      if ((action == TaskAction.complete || action == TaskAction.reopen) &&
          result.any((row) => row.read(t.recurrence) != null)) {
        for (final id in chunk) {
          await setCompleted(id, action == TaskAction.complete);
        }
        continue;
      }
      final changes = <TaskChange>[];
      for (final id in chunk) {
        final row = rows[id]!;
        void change(Map<String, Object?> fields, TasksCompanion values) {
          changes.add((id: id, fields: fields, values: values));
        }

        switch (action) {
          case TaskAction.complete:
          case TaskAction.reopen:
            final value = action == TaskAction.complete;
            if (row.read(t.completed) != value) {
              change({
                'completed': value,
              }, TasksCompanion(completed: Value(value)));
            }
          case TaskAction.important:
          case TaskAction.unmark:
            final value = action == TaskAction.important;
            if (row.read(t.important) != value) {
              change({
                'important': value,
              }, TasksCompanion(important: Value(value)));
            }
          case TaskAction.today:
            if (today == null) throw ArgumentError.notNull('today');
            if (row.read(t.myDay) != today) {
              change({
                'myDay': _checkedDate(today),
              }, TasksCompanion(myDay: Value(today)));
            }
          case TaskAction.trash:
          case TaskAction.restore:
            final value = action == TaskAction.trash;
            change({'deleted': value}, TasksCompanion(deleted: Value(value)));
        }
      }
      await _writeChanges(changes);
      if (action == TaskAction.complete || action == TaskAction.reopen) {
        await _recordCompletions(
          changes.map((c) => c.id),
          action == TaskAction.complete,
        );
      }
    }
  });

  Future<void> _writeChanges(List<TaskChange> changes) async {
    if (changes.isEmpty) return;
    if (changes.length == 1) {
      final c = changes.single;
      return _writeTask(c.id, c.fields, c.values);
    }
    await db.recordTaskChanges(changes);
  }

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
    final t = db.tasks;
    final items =
        await (db.selectOnly(t)
              ..addColumns([t.id, t.position])
              ..where(
                t.deleted.equals(false) &
                    t.pausedCopy.not() &
                    t.completed.equals(false) &
                    (list == null ? t.listId.isNull() : t.listId.equals(list)),
              )
              ..orderBy([
                OrderingTerm.asc(t.position),
                OrderingTerm.desc(t.createdAt),
                OrderingTerm.asc(t.id),
              ]))
            .get();
    final index = items.indexWhere((row) => row.read(t.id) == id);
    final target = index + (up ? -1 : 1);
    if (target < 0 || target >= items.length) return;
    final changes = <TaskChange>[];
    for (var i = 0; i < items.length; i++) {
      final row =
          items[i == target
              ? index
              : i == index
              ? target
              : i];
      if (row.read(t.position) != i) {
        changes.add((
          id: row.read(t.id)!,
          fields: {'position': i},
          values: TasksCompanion(position: Value(i)),
        ));
      }
    }
    await _writeChanges(changes);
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
