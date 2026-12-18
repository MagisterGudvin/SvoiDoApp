# Состояние проекта

Ветка codex/svoido-017, [PR № 2](https://github.com/MagisterGudvin/SvoiDoApp/pull/2). Версия 0.17.0+32 в разработке. Распространяется 0.16.0+31. Схема SQLite 12, протокол Диска v1 не менялся. В gh-pages обновлены политика и страницы справки. Для обновления опубликованного APK требуется отдельный выпуск.

Локально на Flutter 3.50.1 прошли analyze и 163 теста. [Android для 1049b5f](https://github.com/MagisterGudvin/SvoiDoApp/actions/runs/50324575964) прошёл до добавления защищённых копий, быстрого виджета и таймера. В [запуске 4c11b3e](https://github.com/MagisterGudvin/SvoiDoApp/actions/runs/50366209160) обе release-сборки собраны, но SDK Manager прервал установку образа API 35 с ошибкой Error reading Zip content from a SeekableByteChannel. Добавлены повторные попытки. Сверяйте последнюю проверку с HEAD. Локально сборка остановилась с сообщением «No Android SDK found». Подпись и запуск подписанных APK проверяются отдельно через Android distribution из main. Для текущей версии используйте [инструкцию](../store/PUBLICATION_GUIDE.md).

В 0.16.0 позиции 0–4 и 6–11 соответствуют пейзажам LandscapePainter. Номер 5 оставлен однотонным. При изменении политики синхронизируйте тексты в lib/l10n/app_*.arb и privacy.html в gh-pages.

Начиная с 0.15.1 Android сообщает о каждом новом целом проценте загрузки. Прогресс появится при скачивании следующей версии через клиент 0.15.1.

Виджет использует адаптивные RemoteViews с Android 12 и отдельные размеры для двух ориентаций на более ранних версиях. Артефакт widget-previews содержит два примера на тестовых данных.

В main фон рисуется один раз в WorkspaceFrame. Канал Android регистрируется при доставке. Ранний сигнал на конкретной оболочке телефона пока не воспроизведён.

Проверки координат меню и наследования фона находятся в workspace_tabs_test.dart. [Галерея](DESIGN_SYSTEM.md) обновляется через benchmark/preview_test.dart.
Обе кнопки создания над доком используют CreateButton из lib/app/common.dart. Тест в workspace_tabs_test.dart сверяет координаты текста при масштабе 100% и 180%.

[Выпуск 0.16.0 (31)](https://github.com/MagisterGudvin/SvoiDoApp/releases/tag/v0.16.0) соответствует bde95d8. [Проверки Android](https://github.com/MagisterGudvin/SvoiDoApp/actions/runs/50276759354) и [запуск подписанного APK](https://github.com/MagisterGudvin/SvoiDoApp/actions/runs/50276572117) прошли. Отпечаток закреплён в scripts/android-cert.sha256. При следующем выпуске сохраните [постоянную подпись](UPDATES.md) и увеличьте versionCode.

[Сайт](https://magistergudvin.github.io/SvoiDoApp/) публикуется из корня ветки gh-pages. В ней находятся только статические файлы. При выпуске замените старый APK в gh-pages проверенным файлом релиза. Сверьте license.txt с LICENSE. Обновите ссылки, размер и версию в index.html, ссылку в README.md в main. Проверьте совпадение опубликованного APK с файлом релиза.

История удалённых отчётов доступна в [снимке документации до очистки](https://github.com/MagisterGudvin/SvoiDoApp/tree/929ede68e042d3f008d299face441c63e855edf8/docs).
