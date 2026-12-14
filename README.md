# Maidenhead Wear

A standalone Flutter map for round Wear OS displays. It obtains foreground location from the watch, shows the current Maidenhead locator, and renders a geographically aligned Maidenhead grid over interactive map tiles.

## Features

- Street, topographic, and satellite tile layers; changing layers retains the map camera.
- Pan/zoom, recenter, GPS accuracy/status, grid toggle, and persistent locator settings.
- Maidenhead fields, squares, subsquares, and extended squares (2/4/6/8 characters).
- Geographic grid polylines use exact locator subdivision steps; dense levels are omitted when the visible area would create excessive line rendering.
- Foreground-only location acquisition with permission requests, a 25-second first-fix timeout, a 10-metre stream distance filter, and stream cancellation when the app is backgrounded.
- An optional map-centre locator and dark street style.

## Technology

- **Flutter/Dart** for the watch UI and locator conversion.
- **flutter_map + latlong2** for interactive Web Mercator tile maps and geographic vector overlays. The provider is isolated in `lib/map/map_provider.dart`.
- **geolocator** for Android location permission and the watch's system location provider. Android chooses an available source (including onboard GNSS); this app does not require a connected phone or background location access.
- **shared_preferences** for on-watch settings.

The Android app declares the Wear OS watch feature and `com.google.wearable.standalone=true`, targets API 36, and has a minimum API of 30.

## Map provider setup

Tiles require an API key and network connectivity. This project uses MapTiler's hosted `streets-v2`, `topo-v2`, and `satellite` styles by default. Create a MapTiler account/key and confirm the account plan and style terms permit your intended distribution and watch usage. Configure the key at build/run time:

```sh
flutter pub get
flutter run -d <wear-device-id> --dart-define=MAPTILER_API_KEY=YOUR_KEY
```

For a release build:

```sh
flutter build apk --release --dart-define=MAPTILER_API_KEY=YOUR_KEY
```

The key is embedded in the application and can be extracted from an APK. Use a key with the narrowest provider-side restrictions and quotas available; for sensitive or high-volume deployments, proxy tile requests through a service you control. Do not commit a real key. You can also substitute another licensed XYZ tile service by editing `MapProvider` without changing map, locator, or GPS code. Supply the provider's required attribution in the map UI before distribution.

The app does **not** ship offline map packs or persistent tile caching. `flutter_map` keeps a small in-memory tile buffer during use; the selected provider's network and caching terms apply. Do not point a production build at the public OpenStreetMap community tile endpoint: it is not an unrestricted bulk/offline tile service. Use a provider that explicitly supports your use case if offline maps or durable caching are needed.

Without `MAPTILER_API_KEY`, map tiles are intentionally not requested; GPS, locator, settings, and the grid still run, and the map shows a configuration notice.

## Permissions and standalone behavior

`android/app/src/main/AndroidManifest.xml` declares internet, coarse location, and fine location. The app requests location at runtime through `geolocator`; a user may grant approximate or precise access. Location is only acquired while the map is active. No `ACCESS_BACKGROUND_LOCATION`, phone app, companion service, or simulated GPS source is used. Enable Location on the watch and grant location access when prompted. A first fix can take time indoors; the UI reports service-off, denied, timed-out, and temporary signal-loss states instead of presenting an old fix as current.

The GPS hardware feature is optional in the manifest so the application remains installable on Wear OS devices without a dedicated GNSS receiver; Android location services may use another available location source on those devices.

## Build and test

Requires a Flutter SDK compatible with Dart `^3.12.2`, Android SDK Platform 36, and a Wear OS 6/API 36 emulator or watch. Build/run from the project root:

```sh
flutter pub get
flutter test
flutter analyze
flutter build apk --release --dart-define=MAPTILER_API_KEY=YOUR_KEY
```

Install the APK on a Wear OS emulator/device with `adb install build/app/outputs/flutter-apk/app-release.apk`. To build an app bundle, use `flutter build appbundle --release --dart-define=MAPTILER_API_KEY=YOUR_KEY`.

The automated tests cover known Maidenhead references (including London), all precisions, geographic cell boundaries, invalid inputs, grid coordinates and render caps, location service/permission failures, layer configuration/switch state, and settings persistence. Also verify runtime GPS permission variants, tile attribution/terms, touch usability on a round display, and GNSS behavior on the target emulator and a physical watch before release. Emulator GPS fixes can be set in the emulator's location controls.

## Project layout

- `lib/services/maidenhead.dart` — provider-independent locator encoding, decoding, and grid steps.
- `lib/services/location_service.dart` — foreground location and testable platform adapter.
- `lib/map/map_provider.dart` — layer definitions and tile URL configuration.
- `lib/map/maidenhead_grid_layer.dart` — geographically aligned grid generation.
- `lib/screens/map_home_screen.dart` — watch map and compact controls.
- `lib/screens/settings_screen.dart` / `lib/models/app_settings.dart` — precision and display preferences.
