# Состояние проекта

Начиная с 0.15.1 Android сообщает о каждом новом целом проценте загрузки. Прогресс появится при скачивании следующей версии через клиент 0.15.1.

Виджет использует адаптивные RemoteViews с Android 12 и отдельные размеры для двух ориентаций на более ранних версиях. Артефакт widget-previews содержит два примера на тестовых данных.

В main фон рисуется один раз в WorkspaceFrame. Канал Android регистрируется при доставке. Ранний сигнал на конкретной оболочке телефона пока не воспроизведён.

Проверки координат меню и наследования фона находятся в workspace_tabs_test.dart. [Галерея](DESIGN_SYSTEM.md) обновляется через benchmark/preview_test.dart.
Обе кнопки создания над доком используют CreateButton из lib/app/common.dart. Тест в workspace_tabs_test.dart сверяет координаты текста при масштабе 100% и 180%.

[Выпуск 0.15.0 (29)](https://github.com/MagisterGudvin/SvoiDoApp/releases/tag/v0.15.0) соответствует c4fd3a2. [Проверки Android](https://github.com/MagisterGudvin/SvoiDoApp/actions/runs/50237239633) и [запуск подписанного APK](https://github.com/MagisterGudvin/SvoiDoApp/actions/runs/50237241619) прошли. Отпечаток закреплён в scripts/android-cert.sha256. При следующем выпуске сохраните [постоянную подпись](UPDATES.md) и увеличьте versionCode.

[Сайт](https://magistergudvin.github.io/SvoiDoApp/) публикуется из корня ветки gh-pages. В ней находятся только статические файлы. При выпуске обновите прямые ссылки на APK, размер и версию в index.html и README.md в main.

История удалённых отчётов доступна в [снимке документации до очистки](https://github.com/MagisterGudvin/SvoiDoApp/tree/929ede68e042d3f008d299face441c63e855edf8/docs).
