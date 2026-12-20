import 'package:svoido/features/files/auto_copies.dart' show backupChannel;
import 'package:svoido/features/files/files.dart';
import 'package:flutter/services.dart';
import 'package:svoido/core/storage/open.dart';
import 'package:svoido/core/storage/database.dart';
import 'package:svoido/features/synchronization/disk_sync.dart';
import 'package:svoido/features/tasks/local_tasks.dart';
import 'package:svoido/features/tasks/day_widget.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:svoido/app/app.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const ProviderScope(child: SvoiDoApp()));
}

// WorkManager starts this isolate without an Activity or a visible Flutter view.
@pragma('vm:entry-point')
Future<void> backgroundSync() async {
  WidgetsFlutterBinding.ensureInitialized();
  await runBackgroundSync(openLocalWorkspace());
}

Future<void> runBackgroundSync(WorkspaceDatabase db) async {
  const channel = MethodChannel('app.svoido.android/yandex');
  var outcome = 'invalid';
  try {
    final account = await channel.invokeMethod<String>('start');
    if (account == null) return;
    final sync = DiskSync(db);
    final preview = await sync.preview(account);
    if (preview.first) return;
    try {
      await sync.sync(account, AndroidDisk(account));
      outcome = 'ok';
    } finally {
      // A download may have committed even if a later upload failed.
      final language = (await db.select(db.localIdentity).getSingle()).language;
      final s = await workspaceStrings(language);
      final tasks = await LocalTasks(db).watchAlarmSchedule().first;
      await channel.invokeMethod<void>('alarms', alarmRows(s, tasks));
    }
  } on PlatformException catch (e) {
    outcome = e.code;
  } on WrongAccount {
    outcome = 'wrongAccount';
  } on Object {
    outcome = 'invalid';
  } finally {
    try {
      await db.close();
    } finally {
      await channel.invokeMethod<void>('complete', outcome);
    }
  }
}

@pragma('vm:entry-point')
Future<void> backgroundDay() async {
  WidgetsFlutterBinding.ensureInitialized();
  await runDayWidget(openLocalWorkspace());
}

@pragma('vm:entry-point')
Future<void> backgroundBackup() async {
  WidgetsFlutterBinding.ensureInitialized();
  await runLocalBackup(openLocalWorkspace());
}

Future<void> runLocalBackup(WorkspaceDatabase db) async {
  var outcome = 'invalid';
  try {
    if (await db.select(db.localIdentity).getSingleOrNull() == null) return;
    final bytes = await DataTransfer(db).export(csv: false);
    if (await backupChannel.invokeMethod<bool>('save', bytes) == true) {
      outcome = 'ok';
    }
  } on Object {
    outcome = 'invalid';
  } finally {
    try {
      await db.close();
    } finally {
      await backupChannel.invokeMethod<void>('complete', outcome);
    }
  }
}
