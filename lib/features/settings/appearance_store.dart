import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:svoido/app/providers.dart';
import 'package:svoido/core/storage/database.dart';
import 'package:svoido/features/profile/local_profiles.dart';
import 'package:svoido/features/profile/profile.dart';

final appearanceStoreProvider = Provider(
  (ref) => AppearanceStore(ref.watch(databaseProvider)),
);
final appearanceProvider = StreamProvider.autoDispose
    .family<AppearanceStyle, String?>(
      (ref, listId) => ref.watch(appearanceStoreProvider).watch(listId),
    );
final appearanceOverrideProvider = StreamProvider.autoDispose
    .family<bool, String>(
      (ref, listId) => ref.watch(appearanceStoreProvider).watchOverride(listId),
    );

class AppearanceStyle {
  const AppearanceStyle({this.accent = 0, this.pattern = 0, this.opacity = 88});
  final int accent;
  final int pattern;
  final int opacity;

  @override
  bool operator ==(Object other) =>
      other is AppearanceStyle &&
      accent == other.accent &&
      pattern == other.pattern &&
      opacity == other.opacity;

  @override
  int get hashCode => Object.hash(accent, pattern, opacity);
}

class AppearanceStore {
  AppearanceStore(this.db);
  final WorkspaceDatabase db;

  String _scope(String? listId) => listId == null ? 'app' : 'list/$listId';

  AppearanceStyle _style(AppearanceSetting? row) => row == null
      ? const AppearanceStyle()
      : AppearanceStyle(
          accent: row.accent,
          pattern: row.pattern,
          opacity: row.opacity,
        );

  Stream<AppearanceStyle> watch(String? listId) {
    final settings = db.select(db.appearanceSettings)
      ..where((s) => s.scope.isIn({'app', _scope(listId)}))
      ..orderBy([(s) => OrderingTerm.desc(s.listId.isNotNull())])
      ..limit(1);
    return settings.watchSingleOrNull().map(_style).distinct();
  }

  Stream<bool> watchOverride(String listId) =>
      (db.select(db.appearanceSettings)
            ..where((s) => s.scope.equals(_scope(listId))))
          .watchSingleOrNull()
          .map((row) => row != null)
          .distinct();

  Future<void> applyApp({AppearanceStyle? style, DisplayTheme? theme}) =>
      db.transaction(() async {
        if (style != null) {
          final current = await (db.select(
            db.appearanceSettings,
          )..where((s) => s.scope.equals(_scope(null)))).getSingleOrNull();
          if (style != _style(current)) await set(null, style);
        }
        if (theme != null) {
          final identity = await db.select(db.localIdentity).getSingle();
          if (theme.name != identity.theme) {
            await LocalProfiles(db).setTheme(theme);
          }
        }
      });

  Future<void> set(String? listId, AppearanceStyle style) {
    final scope = _scope(listId);
    return db.recordChange(
      entityType: 'appearance',
      entityId: scope,
      fields: {
        'inherit': false,
        'accent': style.accent,
        'pattern': style.pattern,
        'opacity': style.opacity,
      },
      write: () => db
          .into(db.appearanceSettings)
          .insertOnConflictUpdate(
            AppearanceSettingsCompanion.insert(
              scope: scope,
              listId: Value(listId),
              accent: style.accent,
              pattern: style.pattern,
              opacity: style.opacity,
            ),
          ),
    );
  }

  Future<void> reset(String listId) {
    final scope = _scope(listId);
    return db.recordChange(
      entityType: 'appearance',
      entityId: scope,
      fields: {'inherit': true},
      write: () => (db.delete(
        db.appearanceSettings,
      )..where((s) => s.scope.equals(scope))).go(),
    );
  }
}
