# Mufasa (موفاسا)

Android app for tracking food macros and gym workouts. Photo of a meal gives an estimated
macro breakdown, and the workout side logs sets, reps and weight against a saved routine.

Everything is local: SQLite for food and workout history, `shared_preferences` for settings.
No account, no server, no analytics. Two things reach the network, both optional: the photo and
food-name estimates go to Google's Gemini API with a key the user supplies, and a barcode lookup
reads the product from Open Food Facts.

UI is Arabic (Egyptian dialect) and English, RTL-first, with a switch in Settings.

## Setup: the Gemini API key

The app ships with no key and runs without one.

A key is a free Gemini API key from Google AI Studio: https://aistudio.google.com/apikey

Two ways to supply it:

- In the app: Settings > Gemini API key, paste it, save. It is stored on the phone only.
- At build time: `flutter run --dart-define=GEMINI_API_KEY=your_key`, or the same flag on
  `flutter build apk`. A key saved in Settings takes priority over the build-time one.

What needs the key:

- Photo scan. Estimating a meal's macros from a photo. Without a key the scan screen stops and
  tells the user the key is missing.
- Adding a food by name. The meal form asks the model for calories and macros per unit and caches
  the answer on the phone. Without a key a food already in that cache still works; a new one does
  not.
- Barcode lookup does not use it. The product is read from Open Food Facts over the internet.
- Everything else works offline with no key: routines, logging sets, the rest timer, weight,
  progress charts and the home-screen widget.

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
4. Add a Gemini API key if you want photo scanning and food lookup by name (see Setup above).

Release build:

```
flutter build apk --release --target-platform android-arm64
```

A release build needs `android/key.properties` pointing at your own keystore. It is not in this
repo; create it with `storeFile`, `storePassword`, `keyAlias`, `keyPassword`.

The release build packs the native libraries compressed (`useLegacyPackaging`), which brings the
arm64 APK from 32.8 MB down to 18.7 MB with no change to how the app runs; Android unpacks them on
install. R8 is off on purpose: the app is handed over as a direct download and the size is handled
by packaging, so nothing is renamed or stripped out of the code that was tested.

## Exercise demo images

The two demo photos per exercise (start and end position, cross-faded on the exercise
screen) are third-party artwork from an exercise library and are not in this repository.
The app expects them at `assets/exercise_media/<id>_0.jpg` and `<id>_1.jpg`, where `<id>`
is the `id` field in `assets/exercise_db.json`. That folder is gitignored. Without it the
app still builds, the exercise screen shows its placeholder, and the guide test skips the
file check.


## Shift mode

Omar works rotating shifts, sometimes more than one kind in a week, so the day is built from
that day's shift rather than from midnight.

- Pick a shift per day (or a day off) on the Shift screen; each date is stored on its own, so
  changing one day never rewrites another.
- A shift is his: name, start, end, how long before it he wakes and how long after it he sleeps.
  The three that ship (morning, evening, night) are only defaults; he can add, rename, retime and
  delete them on the Shift times screen, and the whole set is saved with the rest of the settings.
- The day is anchored to waking: wake, main meal before the shift, a protein snack mid-shift, a
  small meal after the shift that finishes an hour before sleep, and nothing large inside the two
  hours before sleep. Caffeine stops six hours before sleep.
- The plan is built against the app's own target for that day (training or rest, from the adaptive
  estimate) plus the shift-day percentage, and picks meals from what he logged, with interchangeable
  alternatives per slot. Nutrition per 100 g comes from USDA Food Data Central, cited per food.

## Structure

- `lib/l10n/` every UI string, Arabic and English side by side
- `lib/data/` models, SQLite schema and migrations, repositories, seed data
- `lib/services/` Gemini vision call, food lookup, barcode lookup
- `lib/state/` provider `ChangeNotifier`s for settings, food and gym
- `lib/features/` screens: dashboard, food, gym, progress, settings
- `android/app/src/main/res/layout/` home-screen widget layouts (wide and compact)
- `test/` widget, logic and widget-preview tests

## Version

0.12.1 (versionCode 22)

## License

MIT, copyright 2026 Omar Khaled. See [LICENSE](LICENSE).
