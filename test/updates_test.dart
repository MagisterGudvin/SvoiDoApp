import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:svoido/features/updates/updates.dart';
import 'package:svoido/l10n/strings.dart';

void main() {
  const channel = MethodChannel('app.svoido.android/updates');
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
      final messenger = t.binding.defaultBinaryMessenger;
      messenger.setMockMethodCallHandler(channel, (call) async {
        calls.add(call.method);
        if (call.method == 'check') {
          expect(call.arguments, scenario == 'manual');
          return {
            'version': '0.13.8',
            'code': 28,
            'size': 65000000,
            'ready': scenario == 'permission',
            'unmetered': scenario != 'metered',
          };
        }
        if (call.method == 'download') {
          expect(call.arguments, scenario == 'manual');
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
      if (scenario == 'metered' || scenario == 'manual') {
        expect(calls, ['check']);
        await t.tap(find.text(scenario == 'manual' ? 'Download' : 'Later'));
        await t.pumpAndSettle();
        if (scenario == 'metered') {
          expect(calls, ['check']);
          return;
        }
      }
      if (scenario == 'rejected') {
        expect(calls, ['check', 'download']);
        expect(find.text('Install'), findsNothing);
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
