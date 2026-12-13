import 'package:flutter/services.dart';
import 'package:svoido/core/storage/open.dart';
import 'package:svoido/core/storage/database.dart';
import 'package:svoido/features/synchronization/disk_sync.dart';
import 'package:svoido/features/tasks/local_tasks.dart';
import 'package:svoido/l10n/strings.dart';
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
      final code = language == 'system'
          ? WidgetsBinding.instance.platformDispatcher.locale.languageCode
          : language;
      final s = await Strings.delegate.load(Locale(code == 'ru' ? 'ru' : 'en'));
      final tasks = await LocalTasks(db).watchReminders().first;
      await channel.invokeMethod<void>('alarms', [
        for (final t in tasks)
          {
            'id': t.id,
            'title': t.draft.title,
            'time': t.draft.reminder!,
            'label': s.reminder,
            'finish': s.finish,
            'snooze': s.snooze,
            'open': s.openTask,
          },
      ]);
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
