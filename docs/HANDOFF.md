# Состояние проекта

В 0.16.0 позиции 0–4 и 6–11 соответствуют пейзажам LandscapePainter. Номер 5 оставлен однотонным. При изменении политики синхронизируйте тексты в lib/l10n/app_*.arb и privacy.html в gh-pages.

Начиная с 0.15.1 Android сообщает о каждом новом целом проценте загрузки. Прогресс появится при скачивании следующей версии через клиент 0.15.1.

Виджет использует адаптивные RemoteViews с Android 12 и отдельные размеры для двух ориентаций на более ранних версиях. Артефакт widget-previews содержит два примера на тестовых данных.

В main фон рисуется один раз в WorkspaceFrame. Канал Android регистрируется при доставке. Ранний сигнал на конкретной оболочке телефона пока не воспроизведён.

Проверки координат меню и наследования фона находятся в workspace_tabs_test.dart. [Галерея](DESIGN_SYSTEM.md) обновляется через benchmark/preview_test.dart.
Обе кнопки создания над доком используют CreateButton из lib/app/common.dart. Тест в workspace_tabs_test.dart сверяет координаты текста при масштабе 100% и 180%.

[Выпуск 0.15.1 (30)](https://github.com/MagisterGudvin/SvoiDoApp/releases/tag/v0.15.1) соответствует 39c0589. [Проверки Android](https://github.com/MagisterGudvin/SvoiDoApp/actions/runs/50267109898) и [запуск подписанного APK](https://github.com/MagisterGudvin/SvoiDoApp/actions/runs/50267109746) прошли. Отпечаток закреплён в scripts/android-cert.sha256. При следующем выпуске сохраните [постоянную подпись](UPDATES.md) и увеличьте versionCode.

[Сайт](https://magistergudvin.github.io/SvoiDoApp/) публикуется из корня ветки gh-pages. В ней находятся только статические файлы. При выпуске замените старый APK в gh-pages проверенным файлом релиза. Сверьте license.txt с LICENSE. Обновите ссылки, размер и версию в index.html, ссылку в README.md в main. Проверьте совпадение опубликованного APK с файлом релиза.

История удалённых отчётов доступна в [снимке документации до очистки](https://github.com/MagisterGudvin/SvoiDoApp/tree/929ede68e042d3f008d299face441c63e855edf8/docs).
