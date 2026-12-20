import 'package:drift/drift.dart' show DatabaseConnection;
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:svoido/app/app.dart';
import 'package:svoido/app/providers.dart';
import 'package:svoido/core/storage/database.dart';
import 'package:svoido/features/profile/local_profiles.dart';
import 'package:svoido/features/profile/profile.dart';
import 'package:svoido/features/profile/yandex_screen.dart';

void main() {
  for (final (width, scale, theme) in [
    (400.0, 1.0, DisplayTheme.dark),
    (320.0, 1.6, DisplayTheme.light),
  ]) {
    testWidgets('Disk action spacing and dialog at $width dp, scale $scale', (
      t,
    ) async {
      t.view.physicalSize = Size(width, 800);
      t.view.devicePixelRatio = 1;
      t.platformDispatcher.textScaleFactorTestValue = scale;
      addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
      addTearDown(t.view.reset);
      final db = WorkspaceDatabase(
        DatabaseConnection(
          NativeDatabase.memory(),
          closeStreamsSynchronously: true,
        ),
      );
      await db.createLocalProfile();
      await LocalProfiles(db).setLanguage(AppLanguage.ru);
      await LocalProfiles(db).setTheme(theme);
      final messenger = t.binding.defaultBinaryMessenger;
      messenger.setMockMethodCallHandler(
        accountChannel,
        (call) async => {
          'state': 'connected',
          'account': 'one',
          'name': 'Алексей',
        },
      );
      addTearDown(
        () => messenger.setMockMethodCallHandler(accountChannel, null),
      );
      await t.pumpWidget(
        ProviderScope(
          overrides: [databaseProvider.overrideWithValue(db)],
          child: const SvoiDoApp(),
        ),
      );
      await t.pumpAndSettle();
      GoRouter.of(t.element(find.byKey(const ValueKey('tab-0'))))
          .push('/cloud');
      await t.pumpAndSettle();
      Finder button(String text) => find.ancestor(
        of: find.text(text),
        matching: find.byWidgetPredicate(
          (widget) => widget is ButtonStyleButton,
        ),
      );
      final sync = button(scale == 1 ? 'Синхронизировать' : 'Начать обмен');
      final first = t.getRect(sync);
      final check = t.getRect(button('Проверить доступ к Диску'));
      final cards = find.descendant(
        of: find.byType(CloudInfoScreen),
        matching: find.byType(Card),
      );
      expect(cards, findsNWidgets(2));
      final profile = t.getRect(cards.first);
      final switches = t.getRect(cards.last);
      for (final rect in [profile, first, check, switches]) {
        expect(rect.left, 16);
        expect(rect.right, width - 16);
        expect(rect.height, greaterThanOrEqualTo(48));
      }
      expect(first.top - profile.bottom, 12);
      expect(check.top - first.bottom, 12);
      expect(switches.top - check.bottom, 12);
      await t.ensureVisible(sync);
      await t.pumpAndSettle();
      await t.tap(sync);
      await t.pumpAndSettle();
      final cancel = t.getRect(button('Отмена'));
      final confirm = t.getRect(button('Объединить'));
      if (scale > 1) {
        expect(confirm.top - cancel.bottom, greaterThanOrEqualTo(8));
      } else {
        expect(confirm.left - cancel.right, greaterThanOrEqualTo(8));
      }
      expect(confirm.bottom, lessThan(800));
      await t.pumpWidget(const SizedBox.shrink());
      await t.pumpAndSettle();
      await db.close();
    });
  }

  testWidgets(
    'List name retains focus and save stays reachable above a landscape keyboard',
    (t) async {
      t.view.physicalSize = const Size(640, 320);
      t.view.devicePixelRatio = 1;
      t.platformDispatcher.textScaleFactorTestValue = 1.8;
      addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
      addTearDown(t.view.reset);
      final db = WorkspaceDatabase(
        DatabaseConnection(
          NativeDatabase.memory(),
          closeStreamsSynchronously: true,
        ),
      );
      await db.createLocalProfile();
      await t.pumpWidget(
        ProviderScope(
          overrides: [databaseProvider.overrideWithValue(db)],
          child: const SvoiDoApp(),
        ),
      );
      await t.pumpAndSettle();
      await t.tap(find.byKey(const ValueKey('tasks-more')));
      await t.pumpAndSettle();
      await t.tap(find.byKey(const ValueKey('manage-lists')));
      await t.pumpAndSettle();
      await t.tap(find.byTooltip('New list'));
      await t.pumpAndSettle();
      final field = find.byType(TextField);
      await t.enterText(field, 'Work');
      await t.pumpAndSettle();
      final state = t.state<EditableTextState>(find.byType(EditableText));
      for (final bottom in [80.0, 160.0, 0.0, 160.0]) {
        t.view.viewInsets = FakeViewPadding(bottom: bottom);
        await t.pumpAndSettle();
        expect(
          t.state<EditableTextState>(find.byType(EditableText)),
          same(state),
        );
        expect(state.widget.focusNode.hasFocus, isTrue);
        expect(state.widget.controller.text, 'Work');
      }
      expect(field.hitTestable(), findsOneWidget);
      final save = find.text('Create');
      await t.ensureVisible(save);
      await t.pumpAndSettle();
      expect(t.getBottomRight(save).dy, lessThan(160));
      await t.tap(save.hitTestable());
      t.view.resetViewInsets();
      await t.pumpAndSettle();
      expect(find.byType(AlertDialog), findsNothing);
      expect(find.text('Work'), findsOneWidget);
      await t.pumpWidget(const SizedBox.shrink());
      await t.pumpAndSettle();
      await db.close();
    },
  );
}
