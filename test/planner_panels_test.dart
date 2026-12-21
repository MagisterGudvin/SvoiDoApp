import 'dart:convert';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:svoido/core/storage/database.dart';
import 'package:svoido/features/tasks/day_widget.dart';
import 'package:svoido/features/tasks/local_tasks.dart';
import 'package:svoido/features/tasks/planner_panels.dart';
import 'package:svoido/features/tasks/task.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late WorkspaceDatabase db;
  late LocalTasks repo;
  setUp(() async {
    db = WorkspaceDatabase(NativeDatabase.memory());
    await db.createLocalProfile();
    repo = LocalTasks(db);
  });
  tearDown(() => db.close());
  Future<Map<String, Object>> read(Map<String, String> configs) async =>
      panelSnapshot(
        db,
        await workspaceStrings('ru'),
        DateTime(2026, 12, 30, 22),
        configs,
      );
  test(
    'List panel uses default newest order even after manual moves',
    () async {
      await repo.createTask('a', const TaskDraft(title: 'Old'));
      await repo.createTask('b', const TaskDraft(title: 'New'));
      await db.customStatement(
        "UPDATE tasks SET created_at=1, position=0 WHERE id='a'",
      );
      await db.customStatement(
        "UPDATE tasks SET created_at=2, position=5 WHERE id='b'",
      );
      final panels = await read({'1': '{"kind":"list"}'});
      final rows = (panels['1'] as Map)['rows'] as List;
      expect(rows.first['path'], 'task/b');
      expect(rows.last['path'], 'task/a');
    },
  );
  test('Week crosses a year and hides notes, times outside the day and inactive tasks', () async {
    for (final id in ['a', 'b', 'c', 'd']) {
      await repo.createTask(
        id,
        TaskDraft(
          title: 'Private',
          note: 'Secret',
          dueDay: '2026-12-30',
          reminder: id == 'a' ? '2026-12-30T09:05' : '2026-12-30T13:00',
        ),
      );
    }
    await repo.setCompleted('c', true);
    await repo.setDeleted('d', true);
    await repo.createTask(
      'e',
      const TaskDraft(title: 'Last', dueDay: '2027-01-05'),
    );
    await repo.createTask(
      'f',
      const TaskDraft(title: 'Later', dueDay: '2027-01-06'),
    );
    final panels = await read({
      '1': '{"kind":"week"}',
      '2': '{"kind":"week","hidden":true}',
    });
    final rows = (panels['1'] as Map)['rows'] as List;
    expect(rows, hasLength(7));
    expect(rows.first['text'], contains('2   ·   09:05'));
    expect(rows.last['text'], contains('5.01   ·   1'));
    expect(panels.toString(), isNot(contains('Secret')));
    expect(panels.toString(), isNot(contains('Private')));
    expect(panels['2'].toString(), isNot(contains('09:05')));
  });
  test(
    'Independent lists with privacy, completion and stale target handling',
    () async {
      final id = await repo.createList('Семья', '', null);
      await repo.createTask(
        'x',
        TaskDraft(title: 'Покупки', listId: id, note: 'Secret'),
      );
      await repo.createTask('y', TaskDraft(title: 'Готово', listId: id));
      await repo.setCompleted('y', true);
      await repo.createTask('z', const TaskDraft(title: 'Входящие'));
      final config = {'kind': 'list', 'list': id};
      final targets = {
        '1': jsonEncode(config),
        '2': jsonEncode({...config, 'hidden': true}),
        '3': jsonEncode({...config, 'done': true}),
        '4': '{"kind":"list"}',
      };
      final panels = await read(targets);
      expect(panels['1'].toString(), contains('Покупки'));
      expect(panels['1'].toString(), isNot(contains('Готово')));
      expect(panels['2'].toString(), isNot(contains('Семья')));
      expect(panels['2'].toString(), isNot(contains('Покупки')));
      expect(panels['3'].toString(), contains('Готово'));
      expect(panels['4'].toString(), contains('Входящие'));
      expect(panels.toString(), isNot(contains('Secret')));
      await repo.setListDeleted(id, true);
      final stale = await read(targets);
      expect((stale['1'] as Map)['path'], 'panel/1');
      expect(stale.toString(), isNot(contains('Покупки')));
    },
  );
}
