import 'package:drift/drift.dart';
import 'package:svoido/core/storage/database.dart';
import 'package:svoido/features/profile/profile.dart';

class LocalProfiles implements ProfileRepository {
  LocalProfiles(this.db);
  final WorkspaceDatabase db;

  @override
  Stream<LocalProfile?> watch() => db
      .select(db.localIdentity)
      .watchSingleOrNull()
      // Journal sequence numbers change on every local write.
      .distinct(
        (a, b) =>
            a?.profileId == b?.profileId &&
            a?.displayName == b?.displayName &&
            a?.theme == b?.theme &&
            a?.language == b?.language,
      )
      .map(
        (row) => row == null
            ? null
            : LocalProfile(
                row.profileId,
                row.displayName,
                DisplayTheme.values.asNameMap()[row.theme] ??
                    DisplayTheme.system,
                AppLanguage.values.asNameMap()[row.language] ??
                    AppLanguage.system,
              ),
      );

  @override
  Future<void> start() async {
    await db.createLocalProfile();
  }

  @override
  Future<void> rename(String name) async {
    final trimmed = name.trim();
    if (trimmed.length > 100) throw const FormatException('displayName');
    final profile = await db.select(db.localIdentity).getSingle();
    await db.recordChange(
      entityType: 'profile',
      entityId: profile.profileId,
      fields: {'displayName': trimmed},
      write: () => db
          .update(db.localIdentity)
          .write(LocalIdentityCompanion(displayName: Value(trimmed))),
    );
  }

  @override
  Future<void> setTheme(DisplayTheme theme) => db
      .update(db.localIdentity)
      .write(LocalIdentityCompanion(theme: Value(theme.name)));

  @override
  Future<void> setLanguage(AppLanguage language) => db
      .update(db.localIdentity)
      .write(LocalIdentityCompanion(language: Value(language.name)));
}
