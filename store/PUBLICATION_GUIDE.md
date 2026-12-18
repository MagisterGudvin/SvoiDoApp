# Публикация с телефона

1. Войдите в [консоль](https://console.rustore.ru/) и подтвердите личность владельца по подсказкам сервиса. При необходимости включите полную версию сайта.
2. В GitHub откройте Actions → Android distribution → Run workflow на main после включения изменений. Скачайте артефакт SvoiDo-rustore и распакуйте в «Файлах». Используйте только подписанный application/SvoiDo-RuStore.apk с успешно завершившейся проверкой. Не передавайте ключ подписи.
3. Создайте приложение для Android или выберите существующее app.svoido.android. Загрузите APK, проверьте версию и отсутствие REQUEST_INSTALL_PACKAGES. При занятом номере остановитесь. Для следующего выпуска нужен больший общий versionCode.
4. Перенесите тексты metadata, выберите «Полезные инструменты», укажите действующие контакты поддержки. Проверьте возрастную анкету, декларацию данных и разрешений по итоговому пакету. Укажите https://magistergudvin.github.io/SvoiDoApp/privacy.html после проверки опубликованной редакции.
5. Загрузите иконку и актуальные снимки, проверьте кадрирование в предпросмотре. Для проверки офлайн укажите путь «Начать» → «Продолжить на устройстве». Отдельно проверьте вход через Яндекс ID.
6. Выберите ручную публикацию. Решение об отправке на модерацию и последующей публикации принимает владелец.

[Правила модерации и графики](https://www.rustore.ru/help/developers/publishing-and-verifying-apps/requirement-apps) · [Подпись APK и AAB](https://www.rustore.ru/help/developers/publishing-and-verifying-apps/app-publication/apk-signature)

## Загрузка в черновик следующих версий

Первое размещение выполняется через консоль. [API создания черновика](https://www.rustore.ru/help/work-with-rustore-api/api-upload-publication-app/create-draft-version/) требует активную версию. Для последующих обновлений владелец или администратор создаёт отдельную пару ключей [RuStore API](https://www.rustore.ru/help/work-with-rustore-api/api-authorization-process/) с правом загрузки. В Secrets → Actions укажите RUSTORE_KEY_ID и RUSTORE_PRIVATE_KEY (Base64 DER). Не используйте для этого ключ Android.

Подготовьте пустой черновик с ручной публикацией. В Actions выберите Upload APK to an empty RuStore draft на main. Введите номер успешного запуска Android distribution на том же коммите и versionId черновика. Запуск передаст файл в RuStore. Сначала проверяются происхождение, версия, подпись, разрешения и пустой список packages. Если статус неясен, проверьте черновик через [API версии](https://www.rustore.ru/help/work-with-rustore-api/api-upload-publication-app/app-version-detail/) до повтора. По [документации загрузки](https://www.rustore.ru/help/work-with-rustore-api/api-upload-publication-app/apk-file-upload/file-upload-apk/) файл может не отображаться в веб-консоли до отправки на модерацию. Workflow не отправляет версию на проверку.
