# Mufasa (موفاسا)

Android app for tracking food macros and gym workouts. Photo of a meal gives an estimated
macro breakdown, and the workout side logs sets, reps and weight against a saved routine.

Everything is local: SQLite for food and workout history, `shared_preferences` for settings.
No account, no server, no analytics. The only network call is the optional photo estimate,
which goes to Google's Gemini API with a key the user pastes into Settings.

UI is Arabic (Egyptian dialect) and English, RTL-first, with a switch in Settings.

## Stack

- Flutter (Dart SDK ^3.14.0), Material 3
- `provider` for state, `sqflite` for the database, `shared_preferences` for settings
- `fl_chart` for progress charts, `image_picker` for meal photos, `mobile_scanner` for barcodes
- Gemini vision API for the photo estimate (key from Settings or `--dart-define=GEMINI_API_KEY`)
- Kotlin `AppWidgetProvider` + RemoteViews layouts for the home-screen widget

## Run

1. Flutter stable, JDK 17, Android SDK 36.
2. `flutter pub get`
3. `flutter run` on a device or emulator.
4. Settings > paste a free Gemini API key from https://aistudio.google.com/apikey, or run with
   `flutter run --dart-define=GEMINI_API_KEY=your_key`.

Release build:

```
flutter build apk --release --target-platform android-arm64
```

A release build needs `android/key.properties` pointing at your own keystore. It is not in this
repo; create it with `storeFile`, `storePassword`, `keyAlias`, `keyPassword`.

## Structure

- `lib/l10n/` every UI string, Arabic and English side by side
- `lib/data/` models, SQLite schema and migrations, repositories, seed data
- `lib/services/` Gemini vision call, food lookup, barcode lookup
- `lib/state/` provider `ChangeNotifier`s for settings, food and gym
- `lib/features/` screens: dashboard, food, gym, progress, settings
- `android/app/src/main/res/layout/` home-screen widget layouts (wide and compact)
- `test/` widget, logic and widget-preview tests

## Version

0.10.1 (versionCode 15)

## License

MIT, copyright 2026 Omar Khaled. See [LICENSE](LICENSE).
