<div align="center">

# SvoiDo

**Свои дела. Свои правила.**

Планировщик задач для Android, который работает без интернета и регистрации.

**[Скачать APK · 0.14.0](https://github.com/MagisterGudvin/SvoiDoApp/releases/download/v0.14.0/SvoiDo-0.14.0-27.apk)** · [Сайт приложения](https://magistergudvin.github.io/SvoiDoApp/) · [Все версии](https://github.com/MagisterGudvin/SvoiDoApp/releases)

Android 7.0 и новее · 62,9 МиБ · Русский и английский

<img src="docs/previews/modern-day-light.png" width="23%" alt="Задачи на сегодня"> <img src="docs/previews/modern-lists-dark.png" width="23%" alt="Личные списки"> <img src="docs/previews/modern-edit-light.png" width="23%" alt="Параметры задачи и заметка"> <img src="docs/previews/modern-plan-dark.png" width="23%" alt="План со сроками">

</div>

> [!IMPORTANT]
> **Переходите с беты 26?** У неё другая подпись. Перед удалением старой версии сохраните JSON через «Настройки → Импорт и экспорт» вне приложения. Проверьте восстановление на другом устройстве или в отдельном профиле Android. Удаление приложения стирает локальные данные.

## Как организовать день

- В **«Мой день»** добавьте задачи, которыми хотите заняться сегодня. Сроки и исходные списки сохранятся.
- В **«Списках»** разделите рабочие и личные дела. Отметьте важные задачи звёздочкой, чтобы видеть их вместе.
- В **«Плане»** просмотрите задачи со сроками. В карточке задачи добавьте шаги, заметку, напоминание или повтор.
- Установите виджет **«Мой день»** на главный экран Android, чтобы отмечать выполненное, не открывая приложение.

## Установка и обновления

Скачайте APK из [последнего выпуска](https://github.com/MagisterGudvin/SvoiDoApp/releases/latest) и откройте его на телефоне. Если Android запросит разрешение на установку из браузера, выдайте его на время установки. Для работы без аккаунта выберите «Продолжить на устройстве».

С версии 0.14.0 приложение проверяет обновления на GitHub. Ручная проверка доступна в настройках. Установку подтверждаете вы.

## Данные и перенос

Задачи хранятся на устройстве. Для обмена между устройствами можно подключить Яндекс Диск. Синхронизация не использует сквозное шифрование. Храните экспортированные файлы в защищённом месте.

[Перенос из Microsoft To Do](docs/MICROSOFT_TODO.md) · [Безопасность](docs/SECURITY.md) · [Сообщить об ошибке](https://github.com/MagisterGudvin/SvoiDoApp/issues)

<details>
<summary>Для разработчиков</summary>

Flutter 3.50.1, Dart, Riverpod, Drift и SQLite. Для сборки нужны JDK 17 и Android SDK.

```sh
flutter pub get --enforce-lockfile
flutter gen-l10n
dart run build_runner build
flutter run
```

[Проверки](docs/TESTING.md) · [Настройка Яндекс ID](docs/YANDEX_DISK_INTEGRATION.md) · [Подпись APK](docs/UPDATES.md) · [Исходники сайта](https://github.com/MagisterGudvin/SvoiDoApp/tree/gh-pages)

</details>
