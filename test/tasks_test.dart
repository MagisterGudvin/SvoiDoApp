import 'dart:convert';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:svoido/core/storage/database.dart';
import 'package:svoido/core/storage/open.dart';
import 'package:svoido/features/tasks/local_tasks.dart';
import 'package:svoido/features/tasks/task.dart';
import 'package:svoido/features/tasks/steps.dart';

void main() {
  late WorkspaceDatabase db;
  late LocalTasks repo;
  setUp(() async {
    db = WorkspaceDatabase(NativeDatabase.memory(setup: configureSqlite));
    await db.createLocalProfile();
    repo = LocalTasks(db);
  });
  tearDown(() => db.close());
  test(
    'Completion undo only affects new changes and respects newer actions',
    () async {
      for (final id in ['a', 'b']) {
        await repo.createTask(id, TaskDraft(title: id));
      }
      await repo.setCompleted('a', true);
      final first = (await repo.completeWithUndo({'a', 'b'}))!;
      expect(first.count, 1);
      expect(await repo.completeWithUndo({'b'}), isNull);
      await repo.setImportant('b', true);
      await first.undo();
      expect((await repo.watchTask('a').first)!.completed, true);
      expect((await repo.watchTask('b').first)!.completed, false);
      expect((await repo.watchTask('b').first)!.draft.important, true);
      final stale = (await repo.completeWithUndo({'b'}))!;
      await repo.setCompleted('b', false);
      await repo.setCompleted('b', true);
      await expectLater(stale.undo(), throwsStateError);
      expect((await repo.watchTask('b').first)!.completed, true);
    },
  );
  test(
    'Overview ignores note edits but updates for completion and hidden lists',
    () async {
      final id = await repo.createList('Дом', '', null);
      final task = TaskDraft(title: 'Книга', listId: id);
      await repo.createTask('a', task);
      final snapshots = <Map<String, int>>[];
      final sub = repo.watchCounts('2026-12-14').listen(snapshots.add);
      addTearDown(sub.cancel);
      Future<void> settle() async {
        await repo.watchCounts('2026-12-14').first;
        await Future<void>.delayed(Duration.zero);
      }

      await settle();
      await repo.editTask(
        'a',
        task,
        TaskDraft(title: 'Книга', note: 'Заметка', listId: id),
      );
      await settle();
      expect(snapshots, hasLength(1));
      expect(snapshots.single[id], 1);
      await repo.setCompleted('a', true);
      await settle();
      expect(snapshots.last['done'], 1);
      await repo.setListDeleted(id, true);
      await settle();
      expect(snapshots.last['done'], 0);
      expect(snapshots.last['trash'], 1);
      expect(snapshots.last.containsKey(id), isFalse);
    },
  );
  TaskQuery query(TaskScope scope, {String phrase = ''}) => (
    scope: scope,
    listId: null,
    today: '2026-12-03',
    phrase: phrase,
    limit: 80,
  );
  test('Card streams omit notes but search and editing retain them', () async {
    final original = TaskDraft(title: 'Book', note: 'Я' * 20000);
    await repo.createTask('id', original);
    Stream<List<TaskItem>> cards() =>
        repo.watchTasks(query(TaskScope.all), includeNotes: false);
    final events = <List<TaskItem>>[];
    final sub = cards().listen(events.add);
    addTearDown(sub.cancel);
    expect((await cards().first).single.draft.note, isEmpty);
    const changed = TaskDraft(title: 'Book', note: 'Срочно');
    await repo.editTask('id', original, changed);
    final matches = query(TaskScope.search, phrase: 'срочно');
    expect(
      (await repo.watchTasks(matches, includeNotes: false).first).single.id,
      'id',
    );
    expect(
      (await repo.watchTasks(matches).first).single.draft.note,
      changed.note,
    );
    expect((await repo.watchTask('id').first)!.draft.note, changed.note);
    await repo.setImportant('id', true);
    await repo.watchTask('id').first;
    await Future<void>.delayed(Duration.zero);
    expect(events.map((e) => e.single.draft.important), [false, true]);
  });

  test(
    'Deletion and undo reject hidden rows without advancing the journal',
    () async {
      final list = await repo.createList('Work', '', null);
      await repo.createTask('target', TaskDraft(title: 'Book', listId: list));
      await repo.createTask('other', const TaskDraft(title: 'Other'));
      await repo.setListDeleted(list, true);
      final before = await db.select(db.localIdentity).getSingle();
      await expectLater(repo.trashTasks({'target'}), throwsStateError);
      expect(await db.select(db.localIdentity).getSingle(), before);
      await repo.setListDeleted(list, false);
      final undo = await repo.trashTasks({'target'});
      await expectLater(repo.trashTasks({'target'}), throwsStateError);
      await repo.setListDeleted(list, true);
      await expectLater(undo(), throwsStateError);
      await repo.setListDeleted(list, false);
      await undo();
      expect(
        (await db.select(db.tasks).get()).every((t) => !t.deleted),
        isTrue,
      );
    },
  );

  test('SQLite search agrees with Unicode substring matching', () async {
    final drafts = [
      const TaskDraft(title: 'KİТ', note: 'План Team'),
      const TaskDraft(title: 'KiТ', note: 'abc\u0000TEAM'),
      const TaskDraft(title: 'ЁЖ', note: 'СрОчНо 12'),
      const TaskDraft(title: 'День', note: 'ДО\u0000ЗВОНОК'),
      const TaskDraft(title: 'a*b', note: 'ТЕСТ % [1] ?_'),
      TaskDraft(title: 'Я' * 90, note: 'Trip 👋'),
    ];
    for (final (i, draft) in drafts.indexed) {
      await repo.createTask('t$i', draft);
    }
    for (final phrase in [
      'ё',
      'ёж сроч',
      'kiт',
      'KİТ',
      'TEAM',
      'план tea',
      '12',
      'ЗВОНОК',
      'срочно 1',
      'день до',
      '%',
      '[1]',
      '?_',
      '*',
      '👋',
      'trip',
      'я' * 70,
      'еж',
    ]) {
      final results = await repo
          .watchTasks(query(TaskScope.search, phrase: phrase))
          .first;
      expect(
        results.map((r) => r.id),
        unorderedEquals([
          for (final (i, draft) in drafts.indexed)
            if ('${draft.title} ${draft.note}'.toLowerCase().contains(
              phrase.toLowerCase(),
            ))
              't$i',
        ]),
        reason: phrase,
      );
    }
  });

  test(
    'Stale editor cannot overwrite the same field changed elsewhere',
    () async {
      const before = TaskDraft(title: 'A');
      await repo.createTask('t', before);
      await repo.editTask('t', before, const TaskDraft(title: 'B'));
      await expectLater(
        repo.editTask('t', before, const TaskDraft(title: 'C')),
        throwsStateError,
      );
      expect((await repo.watchTask('t').first)!.draft.title, 'B');
      expect(await db.select(db.syncOperations).get(), hasLength(2));
    },
  );
  test(
    'A different draft with an occupied task id remains recoverable',
    () async {
      await repo.createTask('t', const TaskDraft(title: 'Existing'));
      const draft = TaskDraft(title: 'New work');
      await repo.saveDraft('inbox:', draft);
      await expectLater(
        repo.submitDraft('inbox:', 't', draft),
        throwsStateError,
      );
      expect((await repo.readDraft('inbox:'))!.title, draft.title);
    },
  );
  test('Whitespace-only step leaves task and journal intact', () async {
    await repo.createTask('t', const TaskDraft(title: 'Work'));
    await expectLater(
      StepsRepository(db).add('s', 't', '  '),
      throwsFormatException,
    );
    expect(await db.select(db.taskSteps).get(), isEmpty);
    expect(await db.select(db.syncOperations).get(), hasLength(1));
  });
  test('Templates are atomic and preserve the preview order', () async {
    await expectLater(
      repo.createList('Invalid', '', null, initialTasks: ['first', '  ']),
      throwsFormatException,
    );
    expect(await db.select(db.taskLists).get(), isEmpty);
    expect(await db.select(db.tasks).get(), isEmpty);
    expect(await db.select(db.syncOperations).get(), isEmpty);
    final id = await repo.createList(
      'Home',
      '🏠',
      null,
      initialTasks: ['first', 'second', 'third'],
    );
    final tasks = await repo.watchTasks((
      scope: TaskScope.list,
      listId: id,
      today: '2026-12-12',
      phrase: '',
      limit: 80,
    )).first;
    expect(tasks.map((t) => t.draft.title), ['first', 'second', 'third']);
    expect((await db.select(db.syncOperations).get()).length, 4);
  });
  test('List trash hides children across views and preserves individual deletion and steps', () async {
    final id = await repo.createList('Book club', '', null);
    final steps = StepsRepository(db);
    final draft = TaskDraft(
      title: 'Book review',
      listId: id,
      important: true,
      myDay: '2026-12-03',
      dueDay: '2026-12-03',
    );
    await repo.createTask('a', draft);
    await repo.createTask('b', draft);
    await repo.setDeleted('b', true);
    await steps.add('step', 'a', 'Read chapter');
    await steps.complete('step', true);
    await repo.setListDeleted(id, true);
    final before = (await db.select(db.syncOperations).get()).length;
    await repo.setListDeleted(id, true);
    expect((await db.select(db.syncOperations).get()).length, before);
    for (final scope in [
      TaskScope.all,
      TaskScope.important,
      TaskScope.day,
      TaskScope.planned,
      TaskScope.search,
      TaskScope.trash,
    ]) {
      expect(
        await repo.watchTasks(query(scope, phrase: 'Book')).first,
        isEmpty,
      );
    }
    expect(await repo.watchTask('a').first, isNull);
    expect((await repo.watchLists(deleted: true).first).single.id, id);
    expect((await repo.watchCounts('2026-12-03').first)['trash'], 1);
    await expectLater(repo.createTask('c', draft), throwsStateError);
    await repo.setListDeleted(id, false);
    expect(
      (await repo.watchTasks(query(TaskScope.trash)).first).single.id,
      'b',
    );
    expect((await repo.watchTasks(query(TaskScope.day)).first).single.id, 'a');
    expect((await steps.watch('a').first).single.completed, isTrue);
    expect(await repo.watchLists(deleted: true).first, isEmpty);
  });
  test(
    'A retried submit inserts once and smart lists reference the same row',
    () async {
      const draft = TaskDraft(
        title: 'МОЛОКО',
        note: 'В магазине',
        important: true,
        myDay: '2026-12-03',
      );
      await Future.wait([
        repo.createTask('id', draft),
        repo.createTask('id', draft),
      ]);
      expect((await db.select(db.syncOperations).get()).length, 1);
      for (final scope in [
        TaskScope.inbox,
        TaskScope.important,
        TaskScope.day,
      ]) {
        expect((await repo.watchTasks(query(scope)).first).single.id, 'id');
      }
      expect(await repo.watchTasks(query(TaskScope.planned)).first, isEmpty);
      for (final keyword in ['молоко', 'МАГАЗИНЕ']) {
        expect(
          (await repo
                  .watchTasks(query(TaskScope.search, phrase: keyword))
                  .first)
              .single
              .id,
          'id',
        );
      }
      expect(
        await repo.watchTasks(query(TaskScope.search, phrase: '%')).first,
        isEmpty,
      );
      expect((await repo.watchCounts('2026-12-03').first)['day'], 1);
    },
  );
  test(
    'Editing one field preserves changes made since the editor opened',
    () async {
      const original = TaskDraft(title: 'A');
      await repo.createTask('a', original);
      await repo.setImportant('a', true);
      await repo.editTask('a', original, const TaskDraft(title: 'B'));
      final task = (await repo.watchTask('a').first)!;
      expect(task.draft.title, 'B');
      expect(task.draft.important, isTrue);
      final op = (await db.select(db.syncOperations).get()).last;
      expect(jsonDecode(op.fields), {'title': 'B'});
      await repo.setDeleted('a', true);
      expect(await repo.watchTasks(query(TaskScope.all)).first, isEmpty);
      expect(
        (await repo.watchTasks(query(TaskScope.trash)).first).single.id,
        'a',
      );
      await repo.setDeleted('a', false);
      expect(
        (await repo.watchTasks(query(TaskScope.all)).first).single.id,
        'a',
      );
    },
  );
  test('Rejects an invalid date and invalid list without writing a partial operation', () async {
    await expectLater(
      repo.createTask('a', const TaskDraft(title: 'a', dueDay: '2026-02-31')),
      throwsFormatException,
    );
    await expectLater(
      repo.createTask('b', const TaskDraft(title: 'b', listId: 'missing')),
      throwsA(anything),
    );
    expect(await db.select(db.tasks).get(), isEmpty);
    expect(await db.select(db.syncOperations).get(), isEmpty);
  });
  test('Moving and renaming a list preserves its tasks and rolls back an invalid destination', () async {
    final group = await repo.createGroup('Home');
    final id = await repo.createList('List', '⭐', null);
    final original = (await repo.watchLists().first).single;
    await repo.createTask('task', TaskDraft(title: 'Buy bread', listId: id));
    await repo.updateList(original, 'Groceries', '🛒', group);
    final moved = (await repo.watchLists().first).single;
    expect(moved.groupId, group);
    expect(moved.name, 'Groceries');
    expect((await repo.watchTask('task').first)?.draft.listId, id);
    final last = (await db.select(db.syncOperations).get()).length;
    await expectLater(
      repo.updateList(moved, 'Bad move', '', 'missing'),
      throwsA(anything),
    );
    expect((await db.select(db.syncOperations).get()).length, last);
    expect((await repo.watchLists().first).single, moved);
    await repo.renameGroup(group, 'Household');
    expect((await repo.watchGroups().first).single.name, 'Household');
  });
}
