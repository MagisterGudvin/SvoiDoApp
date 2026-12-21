# Состояние проекта

После 0.18.0 в ветке qa/pre-release проверены отмена вставки, стартовая вкладка, загрузка списков и поиск. [Результаты и проверки на Xiaomi 14](TESTING.md#qa). Версия приложения, подпись, SQLite 12 и протокол v1 не менялись. Перед выпуском потребуется новый versionCode выше 33.

При добавлении экранов со списками используйте GlassScaffold и внутренние отступы GlassList или glassSlivers. [Примеры прокрутки](SMART_TABS.md).

[SvoiDo 0.18.0 (33)](https://github.com/MagisterGudvin/SvoiDoApp/releases/tag/v0.18.0) опубликован из main на коммите 9f7f125 после объединения [PR № 4](https://github.com/MagisterGudvin/SvoiDoApp/pull/4). Подпись APK проверена, SHA-256 файла `6a333a8ba70fbef9c4461b46a23d6a53d75b1b374f1c0d965875897a10f9d954`. [Устройство вкладок и сценарии APK](SMART_TABS.md). Подсветку вкладок задаёт индикатор TabBar в smart_tabs.dart. Оформление меню долгого нажатия находится в lib/features/home/tab_menu.dart. Схема базы прежняя. Порядок вкладок хранится на устройстве отдельно от порядка списков в группах.

В выпуск вошли также виджеты и автокопии из [PR № 3](https://github.com/MagisterGudvin/SvoiDoApp/pull/3). Защищённый перенос проверяется только в изолированном тесте. Рабочая синхронизация по-прежнему использует v1. Владелец подтвердил работу Яндекс ID и Диска. Это персональное приложение. Совместные списки и прямой импорт Graph исключены из планов, существующий импорт файлов сохранён. В дополнение к снимку перед первым обменом доступны добровольные ежедневные JSON-копии в локальной папке.

[SvoiDo 0.17.0 (32)](https://github.com/MagisterGudvin/SvoiDoApp/releases/tag/v0.17.0) опубликован из main на коммите 79eeb73 после объединения [PR № 2](https://github.com/MagisterGudvin/SvoiDoApp/pull/2). Версия SQLite 12, протокол Диска v1. Для следующего релиза увеличьте versionCode выше 32 в обоих каналах.

Локально на Flutter 3.50.1 прошли analyze и 163 теста. [Проверки PR](https://github.com/MagisterGudvin/SvoiDoApp/actions/runs/50373894618) включали Android Lint, проверку разрешений и тесты на эмуляторе API 35. Дерево файлов релизного коммита совпадает с проверенным. [Подписанный Direct APK](https://github.com/MagisterGudvin/SvoiDoApp/actions/runs/50376562447) дважды открывался на чистом эмуляторе. У скачанного файла проверены SHA-256 по GitHub Releases и подпись v2/v3 по scripts/android-cert.sha256. Живой вход и синхронизацию нужно проверить на устройстве. Публикация в RuStore выполняется отдельно по [инструкции](../store/PUBLICATION_GUIDE.md).

В 0.16.0 позиции 0–4 и 6–11 соответствуют пейзажам LandscapePainter. Номер 5 оставлен однотонным. При изменении политики синхронизируйте тексты в lib/l10n/app_*.arb и privacy.html в gh-pages.

Начиная с 0.15.1 Android сообщает о каждом новом целом проценте загрузки. Прогресс появится при скачивании следующей версии через клиент 0.15.1.

Виджет использует адаптивные RemoteViews с Android 12 и отдельные размеры для двух ориентаций на более ранних версиях. Артефакт widget-previews содержит два примера на тестовых данных.

В main фон рисуется один раз в WorkspaceFrame. Канал Android регистрируется при доставке. Ранний сигнал на конкретной оболочке телефона пока не воспроизведён.

Проверки координат меню и наследования фона находятся в workspace_tabs_test.dart. [Галерея](DESIGN_SYSTEM.md) обновляется через benchmark/preview_test.dart.
Обе кнопки создания над доком используют CreateButton из lib/app/common.dart. Тест в workspace_tabs_test.dart сверяет координаты текста при масштабе 100% и 180%.

[Выпуск 0.16.0 (31)](https://github.com/MagisterGudvin/SvoiDoApp/releases/tag/v0.16.0) соответствует bde95d8. [Проверки Android](https://github.com/MagisterGudvin/SvoiDoApp/actions/runs/50276759354) и [запуск подписанного APK](https://github.com/MagisterGudvin/SvoiDoApp/actions/runs/50276572117) прошли. Отпечаток закреплён в scripts/android-cert.sha256. При следующем выпуске сохраните [постоянную подпись](UPDATES.md) и увеличьте versionCode.

[Сайт](https://magistergudvin.github.io/SvoiDoApp/) публикуется из корня ветки gh-pages. В ней находятся только статические файлы. При выпуске замените старый APK в gh-pages проверенным файлом релиза. Сверьте license.txt с LICENSE. Обновите ссылки, размер и версию в index.html, ссылку в README.md в main. Проверьте совпадение опубликованного APK с файлом релиза.

История удалённых отчётов доступна в [снимке документации до очистки](https://github.com/MagisterGudvin/SvoiDoApp/tree/929ede68e042d3f008d299face441c63e855edf8/docs).
