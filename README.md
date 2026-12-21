<h1 align="center">
  <img src="docs/assets/readme/road-journal.svg" width="100%" alt="TripTrack for iPhone">
</h1>

<p align="center">
  Your Atlas starts under a layer of fog.<br>
  Each drive reveals the roads you took.
</p>

<p align="center">
  <a href="https://apps.apple.com/app/apple-store/id6760650361?pt=128553974&amp;ct=github&amp;mt=8"><img src="docs/assets/readme/app-store-badge.svg" height="36" align="middle" alt="Download on the App Store"></a>
  <a href="https://play.google.com/store/apps/details?id=com.onezee.triptrack"><img src="docs/assets/readme/google-play-badge.png" height="54" align="middle" alt="Get it on Google Play"></a>
</p>

<p align="center">
  <a href="https://trip-track.app">Website</a> ·
  <a href="https://github.com/OneZee23/trip-track-ios/releases/latest">Release</a> ·
  <a href="https://github.com/OneZee23/trip-track-android">Android</a> ·
  <a href="#по-русски">Русский</a>
</p>

<p align="center">
  <img src="docs/assets/readme/route.jpg" width="23%" alt="A recorded drive from Pavlodar to Omsk with the start and finish times">
  <img src="docs/assets/readme/atlas.jpg" width="23%" alt="The Atlas showing roads revealed through the fog">
  <img src="docs/assets/readme/stats.jpg" width="23%" alt="Elevation, speed, time in motion and stops along the route">
  <img src="docs/assets/readme/photos.jpg" width="23%" alt="Photos and a journal entry from the drive">
</p>

## Recording and replay

Start a recording yourself or let your iPhone do it when it detects driving or connects to your car stereo. A Live Activity shows the trip on the Lock Screen. Recording works offline without an account. Maps and cloud features need a connection.

Open a trip to replay the route, check how much time you spent moving and find the photos you took along the way. If you spent several days on the road, group the drives into one journey. The Garage keeps mileage and costs separate for each vehicle.

Zoom in on your neighbourhood in the Atlas and play back how the map filled in. The video keeps the area you chose. In [Rewind 2026](docs/releases/0.9.8/rewind-2026.md), you can turn a year of drives into a postcard.

Recording, trip history and the Atlas are free. Where available, TripTrack PRO adds custom styles and the option to enter a drive you missed.

## Who can see your route?

Trips start out private. You can publish a trip to your profile and followers’ feeds, then decide whether it can also appear in recommendations. A trip on your profile is visible to people who don’t follow you.

Set a home zone or hide a stretch of road, such as the turnoff to a campsite. TripTrack removes those points from the route it syncs and keeps the original on your phone. Cloud Sync is off by default. The iPhone app uses Sign in with Apple. Google sign-in on Android creates a separate account.

> **Before sending a GPX or CSV file**, check its coordinates and timestamps. In 0.9.8, an export from your phone can include the original track, even where the public map has a gap.

[Privacy policy](https://onezee23.github.io/trip-track-ios/privacy-policy.html) · [Report a privacy or security issue privately](SECURITY.md)

## Inside the iOS app

The iPhone app uses SwiftUI and UIKit for the interface, Core Location and Core Motion for recording, and Core Data for local storage. The server and website are separate, private projects.

| Start here | Code and tests |
| --- | --- |
| Recording a drive | [Automatic start](TripTrack/Services/AutoTripService.swift) and [recording state](TripTrack/Services/TripManager.swift) |
| Drawing the Atlas | [MapKit and Metal](TripTrack/Views/MyMap/FogMetal) and [video export](TripTrack/Views/MyMap/AtlasTimelapseExporter.swift) |
| Hiding locations | [Home zone](TripTrack/Models/PrivacyZone.swift), [hidden stretches](TripTrack/Models/HiddenPartsGeometry.swift) and [privacy tests](TripTrackTests/HomePrivacyTrimTests.swift) |
| Lock Screen controls | [Live Activity](TripTrackLiveActivity) and [shared code](TripTrackShared) |

### Build locally

Use Xcode on macOS with the iOS SDK and [XcodeGen](https://github.com/yonaskolb/XcodeGen). The app runs on iOS 17 or later.

```sh
brew install xcodegen
test -f Local.xcconfig || cp Local.xcconfig.example Local.xcconfig
```

Set your development team and API endpoint in `Local.xcconfig`. Leave `SENTRY_DSN` empty to disable crash reporting. For a device build, set your own Debug bundle IDs for the app and Live Activity in [project.yml](project.yml). The extension ID must start with the app ID followed by a dot.

```sh
xcodegen generate
open TripTrack.xcodeproj
```

Choose the **TripTrack** scheme and a Debug destination. Use **Product → Test** for the [unit tests](TripTrackTests) and [UI tests](TripTrackUITests). Regenerate the project after changing `project.yml`. Sign in with Apple and sync require your own configuration and a compatible server.

[Contributing](CONTRIBUTING.md) · [Report a bug](https://github.com/OneZee23/trip-track-ios/issues/new/choose) · [Project notes](CLAUDE.md) · [MIT license](LICENSE)

## По-русски

TripTrack записывает поездки на iPhone с iOS 17 и новее. В Атласе над пройденными дорогами рассеивается туман. Приблизьте свой район и нажмите «Как открывалась карта», чтобы посмотреть, как он менялся с каждой поездкой. Видео можно сохранить в том же масштабе. В разделе «Я» из карты за год можно сделать открытку с [итогами 2026 года](docs/releases/0.9.8/rewind-2026.md).

Начните запись вручную или настройте автозапуск по движению либо при подключении к магнитоле. Для записи не нужны интернет и аккаунт. В истории можно посмотреть маршрут, сравнить время в движении и на остановках, добавить фотографии и объединить поездки за несколько дней в одно путешествие.

Запись, история и Атлас бесплатны. Подписка PRO добавляет оформление и возможность вручную внести пропущенную поездку. Доступность подписки зависит от региона App Store.

По умолчанию поездку видите только вы. Если выбрать «Профиль и подписки», её сможет открыть любой посетитель профиля. В «Интересное» попадают только поездки, для которых вы разрешили рекомендации.

Домашняя зона и скрытые участки вырезаются из маршрута перед синхронизацией. На телефоне остаётся исходная запись. **В версии 0.9.8 в GPX и CSV могут попасть и скрытые точки.** Перед отправкой файла проверьте координаты и время.

Синхронизация изначально выключена. На iPhone вход через Apple, на Android через Google. Это разные аккаунты, поездки между ними не переносятся.

### Локальная разработка

Для сборки нужны macOS, Xcode и XcodeGen. [Команды сборки](#build-locally) создают локальную конфигурацию, если её ещё нет. Укажите свою команду разработчика и адрес API в `Local.xcconfig`. Для установки на iPhone задайте свои идентификаторы приложения и расширения Live Activity в настройках Debug в [project.yml](project.yml). После изменений снова выполните `xcodegen generate`.

[История изменений](CHANGELOG.md) · [Политика конфиденциальности](https://onezee23.github.io/trip-track-ios/privacy-policy-ru.html) · [Документация](docs/README.md)
