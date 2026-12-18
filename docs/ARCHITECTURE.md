# Архитектура

Точка входа — Flutter. Модули в `lib/features` принадлежат конкретным сценариям, платформенные адаптеры — слою данных. Riverpod предоставляет активный репозиторий, GoRouter отвечает за переходы. Направление вызовов для задачи — экран → действие репозитория → транзакция Drift → реактивный запрос → экран. Сеть не участвует в подтверждении локального действия.

`core/storage` содержит типобезопасный интерфейс к SQLite, схему данных и общую границу транзакции сущности и журнала. Протоколу принадлежат значения полей и порядок версий. HTTP-клиент, LoginSDK и WorkManager подключаются через узкие адаптеры.

Для каждого облачного аккаунта предусмотрены отдельные рабочая база, пространство файлов и ключ хранилища токенов. Реестр активного профиля хранится на устройстве. Идентификатор Яндекса привязывается к рабочему пространству после подтверждения пользователем. Настройки устройства отделены от синхронизируемого оформления.

Версии зафиксированы в `.flutter-version`, `pubspec.lock`, Android Gradle Plugin и Gradle Wrapper. Flutter 3.50.1 поставляет Dart 3.14.0. Android API 24 — нижняя граница SDK, в этой версии Flutter compile/target равны 36. [Архив](https://docs.flutter.dev/install/archive) · [Платформы](https://docs.flutter.dev/reference/supported-platforms) · [Drift](https://drift.simonbinder.eu/setup/) · [Riverpod](https://pub.dev/packages/flutter_riverpod) · [GoRouter](https://pub.dev/packages/go_router) · [Material UI](https://pub.dev/packages/material_ui)
