# SvoiDo

«Свои дела. Свои правила.» / *Your tasks. Your rules.*

Приватное Android-приложение на Flutter для личных списков задач. Источником данных служит SQLite на устройстве. Цель облачного режима — синхронизация через папку приложения на личном Яндекс Диске. Текущая готовность описана в [матрице функций](docs/FEATURE_MATRIX.md).

[Посмотреть экраны SvoiDo на русском языке](docs/previews/android-dark.png)

[Описание SvoiDo и сценарии использования](docs/PRODUCT_SPEC.md)

## Запуск

Установите Flutter версии из `.flutter-version`, JDK 17 и Android SDK. Минимальный API — 24. Шаблон закреплённого Flutter использует compile/target 36. Подключите устройство с разрешённой USB-отладкой или запустите Android-эмулятор.

```sh
flutter pub get --enforce-lockfile
flutter gen-l10n
dart run build_runner build
flutter run
```

Команда `scripts/check.sh` проверяет генерацию, формат, анализ, тесты, известные уязвимости Dart-зависимостей и собирает debug APK. Для проверки на устройстве выполните `flutter test integration_test -d <device-id>`. APK появляется в `build/app/outputs/flutter-apk/app-debug.apk`. Команда `flutter build appbundle --release` собирает локальный AAB. Для распространения понадобится отдельно настроенная закрытая подпись.

[Передача работы](docs/HANDOFF.md) · [Дорожная карта](docs/ROADMAP.md) · [Яндекс ID и Диск](docs/YANDEX_DISK_INTEGRATION.md)
