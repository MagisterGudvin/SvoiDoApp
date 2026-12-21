import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:svoido/features/settings/appearance_store.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:svoido/features/home/navigation.dart';
import 'package:svoido/features/updates/updates.dart';
import 'package:svoido/l10n/strings.dart';

void main() {
  const channel = MethodChannel('app.svoido.android/updates');
  testWidgets('Repeated checks share one notice with its original deadline', (
    t,
  ) async {
    t.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    final messenger = t.binding.defaultBinaryMessenger;
    var calls = 0;
    messenger.setMockMethodCallHandler(channel, (call) async {
      calls++;
      return null;
    });
    addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
    await t.pumpWidget(
      const MaterialApp(
        localizationsDelegates: Strings.localizationsDelegates,
        supportedLocales: Strings.supportedLocales,
        home: Scaffold(body: UpdateTile()),
      ),
    );
    final check = find.text('Check for updates');
    final message = find.text('No updates available');
    await t.tap(check);
    await t.pumpAndSettle();
    expect(message, findsOneWidget);
    for (var i = 0; i < 10; i++) {
      await t.tap(check);
      await t.pump(const Duration(milliseconds: 100));
    }
    expect(calls, 1);
    await t.pump(const Duration(milliseconds: 600));
    await t.pumpAndSettle();
    expect(message, findsNothing);
    await t.tap(check);
    await t.pumpAndSettle();
    expect(calls, 2);
    expect(message, findsOneWidget);
    await t.pump(const Duration(seconds: 2));
    await t.pumpAndSettle();
    expect(message, findsNothing);
  });
  for (final manual in [true, false]) {
    testWidgets('Download progress and verification, manual=$manual', (
      t,
    ) async {
      t.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      final download = Completer<bool>();
      final messenger = t.binding.defaultBinaryMessenger;
      messenger.setMockMethodCallHandler(channel, (call) async {
        if (call.method == 'check') {
          return {
            'version': '0.15.1',
            'code': 30,
            'size': 65000000,
            'unmetered': true,
          };
        }
        if (call.method != 'download') throw StateError(call.method);
        return download.future;
      });
      addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
      await t.pumpWidget(
        const MaterialApp(
          localizationsDelegates: Strings.localizationsDelegates,
          supportedLocales: Strings.supportedLocales,
          home: Scaffold(body: UpdateTile()),
        ),
      );
      await t.pumpAndSettle();
      expect(find.textContaining('GitHub'), findsNothing);
      if (manual) {
        await t.tap(find.text('Check for updates'));
        await t.pumpAndSettle();
        await t.tap(find.text('Download'));
      } else {
        checkUpdates(t.element(find.byType(UpdateTile)));
        await t.pump();
      }
      await t.pumpAndSettle();
      expect(find.text('0%'), findsOneWidget);
      Future<void> send(int value) async {
        await messenger.handlePlatformMessage(
          channel.name,
          channel.codec.encodeMethodCall(MethodCall('progress', value)),
          (_) {},
        );
        await t.pump();
      }

      await send(37);
      await send(20);
      await send(101);
      expect(find.text('37%'), findsOneWidget);
      expect(
        t
            .widget<LinearProgressIndicator>(
              find.byType(LinearProgressIndicator),
            )
            .value,
        .37,
      );
      if (!manual) {
        await t.tap(find.byType(CloseButton));
        await t.pump();
        expect(find.text('37%'), findsOneWidget);
      }
      await send(100);
      expect(find.text('Verifying update…'), findsOneWidget);
      download.complete(true);
      await t.pumpAndSettle();
      expect(find.byType(LinearProgressIndicator), findsNothing);
      expect(find.text('Install'), findsOneWidget);
      await t.tap(find.text('Later'));
      await t.pumpAndSettle();
    });
  }
  for (final scenario in ['resume', 'route pop', 'manual check']) {
    final manual = scenario == 'manual check';
    final background = scenario == 'resume';
    testWidgets('Deferred update after $scenario', (t) async {
      t.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      final calls = <String>[];
      final download = Completer<bool>();
      final check = Completer<void>();
      final messenger = t.binding.defaultBinaryMessenger;
      messenger.setMockMethodCallHandler(channel, (call) async {
        calls.add(call.method);
        if (call.method == 'check') {
          if (manual) await check.future;
          return {
            'version': '0.13.8',
            'code': 28,
            'size': 65000000,
            'unmetered': true,
          };
        }
        return download.future;
      });
      addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
      await t.pumpWidget(
        ProviderScope(
          overrides: [
            appearanceProvider('view/all')
                .overrideWith((_) => Stream.value(const AppearanceStyle())),
          ],
          child: const MaterialApp(
            localizationsDelegates: Strings.localizationsDelegates,
            supportedLocales: Strings.supportedLocales,
            home: WorkspaceTabs(
              pages: [
                Scaffold(body: UpdateTile()),
                SizedBox(),
                SizedBox(),
                SizedBox(),
              ],
            ),
          ),
        ),
      );
      await t.pumpAndSettle();
      final context = t.element(find.byType(WorkspaceTabs));
      checkUpdates(context, manual: manual);
      await t.pump();
      expect(calls, manual ? ['check'] : ['check', 'download']);
      if (background) {
        t.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
        t.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
        t.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      } else {
        showDialog<void>(
          context: context,
          builder: (_) => const AlertDialog(title: Text('Editing')),
        );
        await t.pumpAndSettle();
      }
      check.complete();
      download.complete(true);
      await t.pump();
      expect(hasDeferredUpdate, isTrue);
      expect(find.text('Install'), findsNothing);
      if (background) {
        t.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
        t.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
        t.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      } else {
        await t.binding.handlePopRoute();
      }
      await t.pumpAndSettle();
      if (manual) {
        expect(calls, ['check']);
        await t.tap(find.text('Download'));
        await t.pumpAndSettle();
      }
      expect(find.text('Install'), findsOneWidget);
      await t.tap(find.text('Later'));
      await t.pumpAndSettle();
      expect(hasDeferredUpdate, isFalse);
      expect(find.text('Install'), findsNothing);
      expect(calls, ['check', 'download']);
    });
  }

  for (final scenario in [
    'metered',
    'automatic',
    'rejected',
    'permission',
    'manual',
  ]) {
    testWidgets('App updates · $scenario', (t) async {
      t.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      final calls = <String>[];
      final arguments = <String, dynamic>{};
      final messenger = t.binding.defaultBinaryMessenger;
      messenger.setMockMethodCallHandler(channel, (call) async {
        calls.add(call.method);
        arguments[call.method] = call.arguments;
        if (call.method == 'check') {
          return {
            'version': '0.13.8',
            'code': 28,
            'size': 65000000,
            'ready': scenario == 'permission',
            'unmetered': scenario != 'metered',
          };
        }
        if (call.method == 'download' && scenario == 'rejected') {
          throw PlatformException(code: 'signature');
        }
        if (call.method == 'install') {
          return calls.where((c) => c == 'install').length > 1;
        }
        return true;
      });
      addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
      await t.pumpWidget(
        const MaterialApp(
          localizationsDelegates: Strings.localizationsDelegates,
          supportedLocales: Strings.supportedLocales,
          home: Scaffold(body: UpdateTile()),
        ),
      );
      await t.pumpAndSettle();
      if (scenario == 'manual') {
        await t.tap(find.text('Check for updates'));
      } else {
        checkUpdates(t.element(find.byType(UpdateTile)));
      }
      await t.pumpAndSettle();
      expect(arguments["check"], scenario == "manual");
      if (scenario == 'metered' || scenario == 'manual') {
        expect(calls, ['check']);
        await t.tap(find.text(scenario == 'manual' ? 'Download' : 'Later'));
        await t.pumpAndSettle();
        if (scenario == 'metered') {
          expect(calls, ['check']);
          return;
        }
      }
      if (scenario != "permission") {
        expect(arguments["download"], scenario == "manual");
      }
      if (scenario == 'rejected') {
        expect(calls, ['check', 'download']);
        expect(find.text('Install'), findsNothing);
        // The error is no longer queued behind a download snackbar.
        final failure = find.text(
          "APK verification failed. Installation cancelled.",
        );
        expect(failure, findsOneWidget);
        expect(find.byType(LinearProgressIndicator), findsNothing);
        await t.pump(const Duration(seconds: 5));
        await t.pumpAndSettle();
        expect(failure, findsNothing);
        return;
      }
      expect(find.text('Install'), findsOneWidget);
      expect(calls, isNot(contains('install')));
      if (scenario == 'permission') {
        await t.tap(find.text('Install'));
        await t.pumpAndSettle();
        await t.tap(find.text('Install'));
        await t.pumpAndSettle();
        expect(calls, ['check', 'install', 'install']);
      } else {
        await t.tap(find.text('Later'));
        await t.pumpAndSettle();
        expect(calls, ['check', 'download']);
      }
    });
  }
}
