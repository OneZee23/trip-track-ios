# Кандидат 0.9.7 (111)

18 декабря 2026 года Apple приняла заявку на проверку. Статус `WAITING_FOR_REVIEW`, выпуск ручной (`MANUAL`). В App Store остаётся 0.9.5 (106).

- Повод: запуск умной ленты (Smart Feed) и трёхуровневой приватности,
  а также публичный выпуск всех изменений 0.9.6 (таймлапс тумана и экспорт
  видео, настройки страницами, обновлённый профиль, исправления режима съёмки),
  поскольку 0.9.6 в App Store отдельно не выходила. Спека: `smart-feed.md`.
- Ветка `work/0.9.7` от `work/0.9.6` (`660d92cf chore: build 110`).
- Модель данных: CoreData `v26` (добавлен `excludeFromDiscovery: Bool` с
  дефолтом `false`, лёгкая миграция поверх `v25`).
- Бэкенд 0.9.7 выкачен в прод (`https://api.trip-track.app`, коммит
  `5cd04f5e7f7f52ac6313a5a73b1d85868d999874`), 1740/1740 тестов на PostgreSQL,
  бэкфилл исторических дат (210/210) и обратная совместимость со старыми
  версиями проверены. Живая проверка `discovery` против `all` подтвердила
  разнообразие авторов, приоритет поездок с фото/описаниями и работу `seen`.
- Тесты iOS на `b8b50b55`: `SmartFeedTests` (23/23), `LocalizationTests`
  (31/31) и связанные наборы (92/92) зелёные; сборка `Release`
  `generic/platform=iOS` (`arm64`) без ошибок и без предупреждений; живой
  рендер ленты в симуляторе против прода проверен (`POST /social/feed` 200).
- Android: готовится параллельно сборка `0.9.7 (23)` с той же умной лентой
  и публикацией в Google Play (ручной выпуск).

## Архив и загрузка 18 декабря 2026 года

Время московское (UTC+3). Исходный коммит `51be531c268b10b1fbfecc35f0670d490ff9dcce`.

- В 13:34:07 запущен `bash archive-111.sh`. В 13:44:19 завершились сборка Release и проверка `python3 verify.py`. Архив хранится в `~/Desktop/TripTrack/ASC/TripTrack-0.9.7-111.xcarchive`. Логи и `archive-verification.json` лежат рядом в `build-111-verification/`.
- SHA-256 дерева архива `55d4cd3cbcd3f4101fd06bae7f4ff31d4460b580253ef5d062d0aeece54fb154`. Для каждого файла в порядке сортировки путей в хеш входят относительный путь в UTF-8, нулевой байт и 32 байта SHA-256 содержимого.
- Подпись Apple Development проверена через `codesign --verify --deep --strict`. UUID приложения и Live Activity совпали с соответствующими dSYM. Подтверждены версия 0.9.7 (111), iOS SDK 27.2, Core Data v26, production API, наличие Sentry DSN и фоновый режим location. В бинарнике нет отладочных флагов (47 из исходников плюс контрольный список), в приложении нет тестового каталога StoreKit. Отслеживаемые файлы не изменились. В логе архива есть предупреждения Swift об изоляции и Sendable.
- В 13:44:25 запущен `bash upload-111.sh`. В 13:44:26 Xcode завершил экспорт с кодом 70 до отправки файла. Ошибка `exportArchive Failed to Use Accounts`. Сообщение Xcode: “App Store Connect access for ‘J52AX8YA9Y’ is required. Ensure that your Apple Account usernames and passwords are correct in Accounts settings.” Доступного локального ключа команды ASC не найдено.
- В 13:46:33 `node check-111.mjs` вернул `MISSING`. После повторного входа в Xcode сверили SHA-256 архива. Хеш совпал, пересборка не понадобилась.
- В 14:07:39 повторно запущен `bash upload-111.sh`. В 14:10:10 Xcode подтвердил `Upload succeeded` и `EXPORT SUCCEEDED`.
- С 14:07:50 до 14:08:00 `sentry-dsyms.sh` загрузил в `triptrack-m9/apple-ios` оба dSYM с исходниками. Sentry подтвердил четыре файла для TripTrack и Live Activity.

## TestFlight и App Review

- В 14:13:42 `node check-111.mjs` впервые вернул `VALID`. В 14:13:44 `node set-test-notes-111.mjs` подтвердил совпадение What to Test для `ru` и `en-US`.
- В 14:13:51 `node create-097.mjs` подтвердил создание версии 0.9.7 с ручным выпуском. В 14:14:00 `node set-review-notes-097.mjs` подтвердил совпадение заметок для ревью. В 14:14:11 `node set-whatsnew-097.mjs` подтвердил совпадение What's New во всех 12 локалях (`de-DE`, `en-US`, `es-ES`, `fi`, `fr-FR`, `id`, `it`, `pl`, `pt-BR`, `ru`, `tr`, `uk`).
- В 14:14:15 `node manual.mjs` повторно подтвердил `MANUAL`. Скрипт `OWNER_GO=1 node submit-097-111.mjs` привязал сборку 111, проверил привязку и отправил версию на ревью. В 14:14:34 Apple вернула `WAITING_FOR_REVIEW` для версии и заявки `082ef35b-6679-4801-a9a1-e362b87be877`. Ответы на анкеты не меняли.
- В 14:14:35 `node readback.mjs` подтвердил статус `WAITING_FOR_REVIEW`, выпуск `MANUAL`, сборку 111 (`VALID`, ID `94110115-5347-4f5d-8d35-9068c1713c1a`), все 12 локалей, заметки для ревью и оба текста TestFlight. Результат сохранён в `build-111-verification/final-state.json`.
