enum DisplayTheme { system, light, dark, amoled }

enum AppLanguage { system, ru, en }

final class LocalProfile {
  const LocalProfile(this.id, this.name, this.theme, this.language);
  final String id;
  final String name;
  final DisplayTheme theme;
  final AppLanguage language;
}

abstract interface class ProfileRepository {
  Stream<LocalProfile?> watch();
  Future<void> start();
  Future<void> rename(String name);
  Future<void> setTheme(DisplayTheme theme);
  Future<void> setLanguage(AppLanguage language);
}
