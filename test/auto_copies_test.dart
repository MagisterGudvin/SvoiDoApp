import 'package:drift/native.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:svoido/core/storage/database.dart';
import 'package:svoido/features/files/auto_copies.dart';
import 'package:svoido/features/files/files.dart';
import 'package:svoido/features/tasks/local_tasks.dart';
import 'package:svoido/features/tasks/task.dart';
import 'package:svoido/main.dart' show runLocalBackup;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  tearDown(() => messenger.setMockMethodCallHandler(backupChannel, null));
  test(
    'Scheduled backup round trips through the standard import without identity',
    () async {
      final db = WorkspaceDatabase(NativeDatabase.memory());
      final profile = await db.createLocalProfile();
      await LocalTasks(db)
          .createTask('task', const TaskDraft(title: 'Молоко', note: 'данные'));
      Uint8List? bytes;
      String? outcome;
      messenger.setMockMethodCallHandler(backupChannel, (call) async {
        if (call.method == 'save') {
          bytes = call.arguments;
          return true;
        }
        outcome = call.arguments;
        return null;
      });
      await runLocalBackup(db);
      expect(outcome, 'ok');
      expect(String.fromCharCodes(bytes!), isNot(contains(profile.profileId)));
      final restored = WorkspaceDatabase(NativeDatabase.memory());
      addTearDown(restored.close);
      await restored.createLocalProfile();
      final transfer = DataTransfer(restored);
      await transfer.apply(await transfer.preview(bytes!));
      expect(
        (await restored.select(restored.tasks).getSingle()).title,
        'Молоко',
      );
    },
  );
  test(
    'Missing profile or lost folder permission never signals success',
    () async {
      var writes = 0;
      final outcomes = <String>[];
      messenger.setMockMethodCallHandler(backupChannel, (call) async {
        if (call.method == 'save') {
          writes++;
          throw PlatformException(code: 'backup');
        }
        outcomes.add(call.arguments);
        return null;
      });
      await runLocalBackup(WorkspaceDatabase(NativeDatabase.memory()));
      final db = WorkspaceDatabase(NativeDatabase.memory());
      await db.createLocalProfile();
      await runLocalBackup(db);
      expect(writes, 1);
      expect(outcomes, ['invalid', 'invalid']);
    },
  );
}
