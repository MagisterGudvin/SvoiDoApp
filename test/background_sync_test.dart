import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:svoido/core/storage/database.dart';
import 'package:svoido/features/profile/yandex_screen.dart';
import 'package:svoido/features/synchronization/disk_sync.dart';
import 'package:svoido/features/tasks/local_tasks.dart';
import 'package:svoido/features/tasks/task.dart';
import 'package:svoido/main.dart' show runBackgroundSync;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test(
    'Headless worker refuses unlinked accounts and resumes after Wi-Fi returns',
    () async {
      final dir = await Directory.systemTemp.createTemp('svoido-job');
      addTearDown(() => dir.delete(recursive: true));
      WorkspaceDatabase open() =>
          WorkspaceDatabase(NativeDatabase(File('${dir.path}/tasks.sqlite')));
      final messenger =
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      var owner = 'one',
          wifi = true,
          result = '',
          alarms = 0,
          uploads = 0,
          requests = 0;
      messenger.setMockMethodCallHandler(accountChannel, (call) async {
        switch (call.method) {
          case 'start':
            return owner;
          case 'complete':
            result = call.arguments as String;
            return null;
          case 'alarms':
            alarms = (call.arguments as List).length;
            return null;
          case 'listPackets':
            requests++;
            if (!wifi) throw PlatformException(code: 'wifi');
            return {'value': '[]'};
          case 'putPacket':
            uploads++;
            return {'value': 'ok'};
          default:
            fail(call.method);
        }
      });
      addTearDown(
        () => messenger.setMockMethodCallHandler(accountChannel, null),
      );
      var db = open();
      await db.createLocalProfile();
      await runBackgroundSync(db);
      expect(requests, 0);
      db = open();
      await DiskSync(db).sync(owner, AndroidDisk(owner), consent: true);
      await LocalTasks(db).createTask(
        't',
        const TaskDraft(title: 'Water', reminder: '2028-01-01T10:00'),
      );
      owner = 'other';
      await runBackgroundSync(db);
      expect(result, 'wrongAccount');
      expect(requests, 1);
      owner = 'one';
      wifi = false;
      await runBackgroundSync(open());
      expect(result, 'wifi');
      expect(uploads, 0);
      wifi = true;
      await runBackgroundSync(open());
      expect(result, 'ok');
      expect(uploads, 1);
      expect(alarms, 1);
      db = open();
      expect((await DiskSync(db).preview(owner)).pending, 0);
      await db.close();
    },
  );
}
