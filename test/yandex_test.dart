import 'dart:async';

import 'package:svoido/features/profile/local_profiles.dart';
import 'package:svoido/features/profile/profile.dart';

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
  testWidgets('One attempt per tap burst, timeout, denial, retry and expiry', (
    t,
  ) async {
    final db = WorkspaceDatabase(
      DatabaseConnection(
        NativeDatabase.memory(),
        closeStreamsSynchronously: true,
      ),
    );
    final messenger = t.binding.defaultBinaryMessenger;
    var calls = 0, linked = false;
    final missing = Completer<Map<String, String>>();
    messenger.setMockMethodCallHandler(accountChannel, (call) async {
      if (call.method == 'connect') {
        calls++;
        if (calls == 1) return missing.future;
        if (calls == 2) throw PlatformException(code: 'denied');
        if (calls == 3) throw PlatformException(code: 'network');
        linked = true;
      } else if (call.method == 'refreshProfile') {
        expect(call.arguments['account'], 'new');
        linked = false;
        return {'state': 'expired'};
      } else {
        expect(call.method, 'status');
      }
      return linked
          ? {'state': 'connected', 'account': 'new', 'name': 'Новое имя 🌙'}
          : {'state': 'local'};
    });
    addTearDown(() => messenger.setMockMethodCallHandler(accountChannel, null));
    await t.pumpWidget(
      ProviderScope(
        overrides: [databaseProvider.overrideWithValue(db)],
        child: const SvoiDoApp(),
      ),
    );
    await t.pumpAndSettle();
    Future<void> tap(Finder f) async {
      await t.ensureVisible(f);
      await t.pumpAndSettle();
      await t.tap(f);
      await t.pumpAndSettle();
    }

    await tap(find.text('Get started'));
    final login = find.text('Sign in with Yandex ID');
    await t.ensureVisible(login);
    await t.pumpAndSettle();
    await t.tap(login);
    await t.tap(login);
    await t.pump();
    await t.pump(const Duration(seconds: 1));
    expect(calls, 1);
    await t.pump(const Duration(minutes: 5));
    await t.pumpAndSettle();
    expect(find.textContaining('timed out'), findsOneWidget);
    missing.complete({'state': 'connected', 'name': 'Old'});
    await t.pumpAndSettle();
    expect(find.text('Old'), findsNothing);
    await tap(find.text('Connect Yandex ID'));
    expect(find.textContaining('Access denied'), findsOneWidget);
    await tap(find.text('Connect Yandex ID'));
    expect(find.textContaining('Could not reach'), findsOneWidget);
    await tap(find.text('Connect Yandex ID'));
    expect(find.bySemanticsLabel(RegExp('Новое имя 🌙')), findsOneWidget);
    await tap(find.byKey(const ValueKey('tab-3')));
    await tap(find.text('Yandex Disk'));
    await tap(find.byTooltip('Refresh name and photo'));
    expect(find.text('Connect Yandex ID'), findsOneWidget);
    await tap(find.byType(BackButton));
    await tap(find.byKey(const ValueKey('tab-0')));
    expect(find.bySemanticsLabel(RegExp('Local profile')), findsOneWidget);
    expect(find.bySemanticsLabel(RegExp('Новое имя 🌙')), findsNothing);
    await t.pumpWidget(const SizedBox.shrink());
    await t.pump();
    await db.close();
  });
  for (final cancel in [false, true]) {
    testWidgets('First launch Yandex ID, cancel = $cancel', (tester) async {
      final db = WorkspaceDatabase(
        DatabaseConnection(
          NativeDatabase.memory(),
          closeStreamsSynchronously: true,
        ),
      );
      final messenger = tester.binding.defaultBinaryMessenger;
      var connected = false, calls = 0, photos = 0;
      messenger.setMockMethodCallHandler(accountChannel, (call) async {
        if (call.method == 'photo') {
          expect(call.arguments['account'], 'one');
          expect(call.arguments['avatar'], '123/test-id');
          photos++;
          throw PlatformException(code: 'network');
        }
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
        expect(find.bySemanticsLabel(RegExp('Ariadna')), findsOneWidget);
        expect(photos, 1);
        final avatar = find.byKey(const ValueKey('dock-avatar'));
        expect(
          find.descendant(of: avatar, matching: find.text('A')),
          findsOneWidget,
        );
        await tap(avatar);
        expect(find.text('Ariadna'), findsOneWidget);
        expect(find.text('Settings'), findsOneWidget);
        expect(photos, 1);
        await tap(find.text('Yandex Disk'));
        await tap(find.text('Sign out on this device'));
        await tap(find.byType(BackButton));
        await tap(find.byKey(const ValueKey('tab-0')));
      }
      expect(find.bySemanticsLabel(RegExp('Ariadna')), findsNothing);
      expect(find.bySemanticsLabel(RegExp('Local profile')), findsOneWidget);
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
      await LocalProfiles(db).setTheme(DisplayTheme.light);
      await LocalTasks(db).createTask(
        'keep',
        const TaskDraft(title: 'Local task', reminder: '2035-01-02T12:30'),
      );
      final queue = (await db.select(db.syncOperations).get()).length;
      var auto = false, wifi = true;
      var listings = 0, attempts = 0;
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
            listings++;
            if (listings == 1) {
              throw PlatformException(code: 'unavailable', details: 503);
            }
            if (listings == 2) {
              throw PlatformException(code: 'diskMissing', details: 404);
            }
            if (listings == 3) {
              const device = '12345678-1234-1234-1234-123456789abc';
              final digest = 'a' * 64;
              return {'value': '["sv1-$device-1-1-$digest.json"]'};
            }
            return {'value': '[]'};
          case 'readPacket':
            throw PlatformException(code: 'diskMissing', details: 404);
          case 'putPacket':
            if (++attempts == 1) {
              throw PlatformException(code: 'unavailable', details: 503);
            }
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

      await tap(find.byKey(const ValueKey('tab-3')));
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
      expect(find.textContaining('HTTP 503'), findsOneWidget);
      expect(find.textContaining('Could not list files'), findsOneWidget);
      expect(find.textContaining('Queued records — 1'), findsOneWidget);
      expect(uploads, 0);
      expect(await db.select(db.diskLink).get(), isEmpty);
      await tap(find.text('Sync now'));
      await tap(find.text('Sync now').last);
      expect(find.textContaining('App folder not found'), findsOneWidget);
      expect(await db.select(db.diskLink).get(), isEmpty);
      expect((await db.select(db.syncOperations).get()).length, queue);
      await tap(find.text('Sync now'));
      await tap(find.text('Sync now').last);
      expect(find.textContaining('Could not download changes'), findsOneWidget);
      expect(find.textContaining('App folder not found'), findsNothing);
      expect(await db.select(db.diskLink).get(), isEmpty);
      await tap(find.text('Sync now'));
      await tap(find.text('Sync now').last);
      expect(find.textContaining('Could not upload changes'), findsOneWidget);
      expect(find.textContaining('Queued records — 1'), findsOneWidget);
      expect((await db.select(db.diskLink).getSingle()).uploaded, 0);
      expect(uploads, 0);
      await tap(find.text('Sync now'));
      expect(find.textContaining('Could not upload changes'), findsNothing);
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
      expect(
        (await db.select(db.tasks).getSingle()).reminder,
        '2035-01-02T12:30',
      );
      expect(
        (await db.select(db.localIdentity).getSingle()).theme,
        DisplayTheme.light.name,
      );
      expect((await db.select(db.syncOperations).get()).length, queue);
      expect((await db.select(db.tasks).getSingle()).title, 'Local task');
      await tap(find.byType(BackButton));
      expect(find.text('Settings'), findsOneWidget);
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
