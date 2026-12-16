import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:svoido/app/providers.dart';
import 'package:svoido/core/storage/database.dart';
import 'package:svoido/features/profile/local_profiles.dart';
import 'package:svoido/features/profile/profile.dart';
import 'package:svoido/features/settings/wall_settings.dart';

final appearanceStoreProvider = Provider(
  (ref) => AppearanceStore(ref.watch(databaseProvider)),
);
final appearanceProvider = StreamProvider.autoDispose
    .family<AppearanceStyle, String?>((ref, listId) {
      // Keep only the finite set of smart views warm between visits.
      if (listId != null && listId.startsWith('view/')) ref.keepAlive();
      return ref.watch(appearanceStoreProvider).watch(listId);
    });
final appearanceOverrideProvider = StreamProvider.autoDispose
    .family<bool, String>(
      (ref, listId) => ref.watch(appearanceStoreProvider).watchOverride(listId),
    );

class AppearanceStyle {
  const AppearanceStyle({
    this.accent = 1,
    this.pattern = 5,
    this.opacity = 100,
    this.rgb,
    this.wall = defaultWall,
    this.percent = 100,
    this.spacing = 0,
    this.light,
  });
  final int accent;
  final int pattern;
  final int opacity;
  final int? rgb;
  final Wall wall;
  final int percent, spacing;
  // The original style is shared until a light override is saved.
  final AppearanceStyle? light;
  AppearanceStyle forLight(bool enabled) => enabled ? light ?? this : this;
  Set<String> get photos => {?wall.image, ?light?.wall.image};
  int get motif => wall.motif >= 6 ? wall.motif : pattern;
  Map<String, Object?> get visual => {
    'rgb': rgb,
    ...wall.fields,
    'percent': percent,
    'spacing': spacing,
    if (light case final variant?)
      'light': {
        'accent': variant.accent,
        'pattern': variant.pattern,
        'opacity': variant.opacity,
        'rgb': variant.rgb,
        ...variant.wall.fields,
      },
  };

  @override
  bool operator ==(Object other) =>
      other is AppearanceStyle &&
      accent == other.accent &&
      pattern == other.pattern &&
      opacity == other.opacity &&
      rgb == other.rgb &&
      wall == other.wall &&
      percent == other.percent &&
      spacing == other.spacing &&
      light == other.light;

  @override
  int get hashCode =>
      Object.hash(accent, pattern, opacity, rgb, wall, percent, spacing, light);
}

class AppearanceStore {
  AppearanceStore(this.db);
  final WorkspaceDatabase db;

  // A slash cannot occur in a personal list UUID.
  String _scope(String? listId) => listId == null
      ? 'app'
      : listId.startsWith('view/')
      ? listId
      : 'list/$listId';

  AppearanceStyle? _light(String? raw) {
    if (raw == null) return null;
    try {
      final data = jsonDecode(raw)['light'];
      if (data is! Map<String, dynamic>) return null;
      final accent = data['accent'] as int;
      final pattern = data['pattern'] as int;
      final opacity = data['opacity'] as int;
      if (accent < 0 ||
          accent > 5 ||
          pattern < 0 ||
          pattern > 5 ||
          opacity < 55 ||
          opacity > 100) {
        return null;
      }
      final visual = readVisual(jsonEncode(data));
      return AppearanceStyle(
        accent: accent,
        pattern: pattern,
        opacity: opacity,
        rgb: visual.rgb,
        wall: visual.wall,
      );
    } on Object {
      return null;
    }
  }

  AppearanceStyle _style(AppearanceSetting? row) {
    if (row == null) return const AppearanceStyle();
    final visual = readVisual(row.visual);
    return AppearanceStyle(
      accent: row.accent,
      pattern: row.pattern,
      opacity: row.opacity,
      rgb: visual.rgb,
      wall: visual.wall,
      percent: visual.percent,
      spacing: visual.spacing,
      light: _light(row.visual),
    );
  }

  Future<bool> usesPhoto(String id) async {
    final rows = await db.select(db.appearanceSettings).get();
    return rows.any((row) => _style(row).photos.contains(id));
  }

  Stream<AppearanceStyle> watch(String? listId) {
    final settings = db.select(db.appearanceSettings)
      ..where((s) => s.scope.isIn({'app', _scope(listId)}))
      ..orderBy([(s) => OrderingTerm.desc(s.scope.equals(_scope(listId)))])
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
        'visual': style.visual,
      },
      write: () => db
          .into(db.appearanceSettings)
          .insertOnConflictUpdate(
            AppearanceSettingsCompanion.insert(
              scope: scope,
              listId: Value(scope.startsWith('view/') ? null : listId),
              accent: style.accent,
              pattern: style.pattern,
              opacity: style.opacity,
              visual: Value(jsonEncode(style.visual)),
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
