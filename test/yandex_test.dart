import 'package:svoido/features/tasks/local_tasks.dart';
import 'package:svoido/features/tasks/task.dart';
import 'package:drift/drift.dart' show DatabaseConnection;
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:svoido/app/app.dart';
import 'package:svoido/app/providers.dart';
import 'package:svoido/core/storage/database.dart';
import 'package:flutter/services.dart';
import 'package:svoido/features/profile/yandex_screen.dart';

void main() {
  for (final cancel in [false, true]) {
    testWidgets('First launch Yandex ID, cancel = $cancel', (tester) async {
      final db = WorkspaceDatabase(
        DatabaseConnection(
          NativeDatabase.memory(),
          closeStreamsSynchronously: true,
        ),
      );
      final messenger = tester.binding.defaultBinaryMessenger;
      var connected = false, calls = 0;
      messenger.setMockMethodCallHandler(accountChannel, (call) async {
        if (call.method == 'connect') {
          calls++;
          if (cancel) throw PlatformException(code: 'cancelled');
          connected = true;
        } else if (call.method == 'disconnect') {
          connected = false;
        } else {
          expect(call.method, 'status');
        }
        return connected
            ? {
                'state': 'connected',
                'name': 'Ariadna',
                'account': 'one',
                'avatar': '123/test-id',
              }
            : {'state': 'local'};
      });
      addTearDown(
        () => messenger.setMockMethodCallHandler(accountChannel, null),
      );
      await tester.pumpWidget(
        ProviderScope(
          overrides: [databaseProvider.overrideWithValue(db)],
          child: const SvoiDoApp(),
        ),
      );
      await tester.pumpAndSettle();
      Future<void> tap(Finder f) async {
        await tester.ensureVisible(f);
        await tester.pumpAndSettle();
        await tester.tap(f);
        await tester.pumpAndSettle();
      }

      await tap(find.text('Get started'));
      expect(calls, 0);
      await tap(find.text('Sign in with Yandex ID'));
      expect(calls, 1);
      if (cancel) {
        expect(find.text('Sign-in cancelled'), findsOneWidget);
        await tap(find.text('Continue on this device'));
      } else {
        expect(find.text('Ariadna'), findsOneWidget);
        final picture = tester.widget<Image>(
          find.byWidgetPredicate((w) => w is Image && w.image is NetworkImage),
        );
        expect(
          (picture.image as NetworkImage).url,
          'https://avatars.yandex.net/get-yapic/123/test-id/islands-200',
        );
        expect(find.text('A'), findsOneWidget);
        await tap(find.byTooltip('Profile menu'));
        await tap(find.text('Yandex Disk'));
        await tap(find.text('Sign out on this device'));
        await tap(find.byType(BackButton));
      }
      expect(find.text('Ariadna'), findsNothing);
      expect(find.text('Local profile'), findsOneWidget);
      expect(await db.select(db.diskLink).get(), isEmpty);
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
      await db.close();
    });
  }
  testWidgets(
    'Login cancellation, offline retry and sign-out preserve local tasks and queue',
    (tester) async {
      final db = WorkspaceDatabase(
        DatabaseConnection(
          NativeDatabase.memory(),
          closeStreamsSynchronously: true,
        ),
      );
      await db.createLocalProfile();
      await LocalTasks(db)
          .createTask('keep', const TaskDraft(title: 'Local task'));
      final queue = (await db.select(db.syncOperations).get()).length;
      var auto = false, wifi = true;
      var uploads = 0, calls = 0, checks = 0, connected = false;
      final messenger = tester.binding.defaultBinaryMessenger;
      messenger.setMockMethodCallHandler(accountChannel, (call) async {
        switch (call.method) {
          case 'acquire':
            return true;
          case 'release':
            return null;
          case 'schedule':
            auto = call.arguments['automatic'] as bool;
            wifi = call.arguments['wifi'] as bool;
          case 'connect':
            if (calls++ == 0) throw PlatformException(code: 'cancelled');
            connected = true;
          case 'checkDisk':
            if (checks++ == 0) throw PlatformException(code: 'network');
            return {
              'state': 'connected',
              'name': 'Ada',
              'account': 'one',
              'disk': 'ok',
            };
          case 'listPackets':
            return {'value': '[]'};
          case 'putPacket':
            expect(call.arguments['account'], 'one');
            expect(call.arguments['body'], contains('Local task'));
            uploads++;
            return {'value': 'ok'};
          case 'disconnect':
            connected = false;
          case 'status':
            break;
          default:
            fail(call.method);
        }
        return connected
            ? {
                'state': 'connected',
                'name': 'Ada',
                'account': 'one',
                'automatic': '$auto',
                'wifi': '$wifi',
              }
            : {'state': 'local'};
      });
      addTearDown(
        () => messenger.setMockMethodCallHandler(accountChannel, null),
      );
      await tester.pumpWidget(
        ProviderScope(
          overrides: [databaseProvider.overrideWithValue(db)],
          child: const SvoiDoApp(),
        ),
      );
      await tester.pumpAndSettle();
      Future<void> tap(Finder f) async {
        await tester.ensureVisible(f);
        await tester.pumpAndSettle();
        await tester.tap(f);
        await tester.pumpAndSettle();
      }

      await tap(find.byTooltip('Profile menu'));
      await tap(find.text('Yandex Disk'));
      await tap(find.text('Connect Yandex ID'));
      expect(find.text('Sign-in cancelled'), findsOneWidget);
      await tap(find.text('Connect Yandex ID'));
      expect(find.text('Ada'), findsOneWidget);
      expect(checks, 0);
      await tap(find.text('Check Disk access'));
      expect(find.textContaining('Could not reach'), findsOneWidget);
      await tap(find.text('Check Disk access'));
      expect(find.text('App folder accessible'), findsOneWidget);
      await tap(find.text('Sync now'));
      expect(
        find.textContaining('Tasks on this device — 1. Lists — 0'),
        findsOneWidget,
      );
      await tap(find.text('Cancel'));
      expect(uploads, 0);
      expect(await db.select(db.diskLink).get(), isEmpty);
      await tap(find.text('Sync now'));
      await tap(find.text('Sync now').last);
      expect(uploads, 1);
      expect(find.textContaining('sent — 1, received — 0'), findsOneWidget);
      await tap(find.text('Automatic sync'));
      expect(auto, isTrue);
      expect(wifi, isTrue);
      await tap(find.text('Wi-Fi only'));
      expect(wifi, isFalse);
      await tap(find.text('Sign out on this device'));
      expect(find.text('Ada'), findsNothing);
      expect(find.text('Connect Yandex ID'), findsOneWidget);
      expect((await db.select(db.syncOperations).get()).length, queue);
      expect((await db.select(db.tasks).getSingle()).title, 'Local task');
      await tap(find.byType(BackButton));
      await tap(find.byTooltip('Profile menu'));
      await tap(find.text('Settings'));
      await tap(find.text('Pre-sync backup'));
      expect(find.textContaining('Tasks — 1, steps — 0'), findsOneWidget);
      await tap(find.text('Cancel'));
      expect((await db.select(db.tasks).get()).length, 1);
      await tap(find.text('Pre-sync backup'));
      await tap(find.text('Add copies'));
      expect(find.textContaining('Copies were added'), findsOneWidget);
      expect((await db.select(db.tasks).get()).length, 2);
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
      await db.close();
    },
  );
}
