# Mufasa (موفاسا) - source snapshot for v0.9.0

Package: `dev.sahha.sahha` (unchanged since the first release, so updates install in place)
Version: `0.9.0` (versionCode 13)
Snapshot taken: 2026-12-05, from the exact tree the shipped v0.9.0 APK was built from.

## What is in this snapshot

- `lib/` - all Dart source (screens, state, data layer, services, l10n strings in English and Egyptian Arabic)
- `test/` - widget, unit and screenshot tests (35 tests)
- `assets/` - exercise database, exercise photos, logo
- `android/` - Android project (manifest, gradle files, resources, launcher icons)
- `pubspec.yaml` + `pubspec.lock` - exact dependency versions
- `symbols/app.android-arm64.symbols` - Dart debug symbols for this build (used to read stack traces; not needed to build)
- `README.md`, `analysis_options.yaml`, `.metadata`, `.gitignore`

Not included, on purpose:

- Build output (`build/`), Dart tool cache (`.dart_tool/`), IDE files (`.idea/`, `*.iml`), `android/.gradle/`
- `android/local.properties` - only holds this machine's SDK paths; regenerate it (see below)
- The signing keystore and any credential. There are no API keys in the source at all.

## Toolchain used for the shipped build

- Flutter 3.50.1, stable channel (framework revision ae9b586f34)
- JDK 17
- Android SDK build-tools 36.0.0, compileSdk 36
- Gradle wrapper as committed in `android/gradle/wrapper`

## Build steps

```
export JAVA_HOME=<jdk17>
export ANDROID_SDK_ROOT=<android-sdk>
export PATH=$JAVA_HOME/bin:$FLUTTER_SDK/bin:$PATH

cd <repo>
flutter pub get
flutter build apk --release --target-platform android-arm64 \
  --tree-shake-icons --split-debug-info=<dir for symbols>
```

The APK lands in `build/app/outputs/flutter-apk/app-release.apk`.

The same APK can be produced through Gradle directly:

```
cd android
./gradlew assembleRelease -Ptarget-platform=android-arm64 \
  -x lintVitalRelease -x lintVitalAnalyzeRelease
```

(`lint` release analysis crashes on a plugin's sources with this toolchain, so it is
switched off in `android/app/build.gradle.kts`; `flutter analyze` and `flutter test`
are the release gate.)

## Checks the shipped build passed

```
flutter analyze          # no errors, no warnings (31 info-level lints)
flutter test             # 35/35 pass
apksigner verify --print-certs app-release.apk
aapt dump badging app-release.apk
```

Expected signing certificate SHA-256:

```
b8b5229441710db2172ca84e5cc686201bc1aeba00ee8b1a26fe328efc17e2a5
```

Expected badging: `package: name='dev.sahha.sahha' versionCode='13' versionName='0.9.0'`,
`application-label:'Mufasa'`, native code `arm64-v8a` only.

## Signing

Releases 0.1.0 through 0.10.0 are all signed by one key: the keystore that began life as
the Android debug keystore and was later given a strong store password. It is not in this
snapshot.

To rebuild a release that installs over the app already on the phone, restore that keystore
and point the build at it:

1. Put the keystore file somewhere outside the project, e.g. `~/.android/mufasa-signing.jks`.
2. Put its store password, alone on one line, in a separate file next to it, e.g.
   `~/.android/mufasa-signing.pass` (mode 0600). In a PKCS12 keystore the key password is
   the store password, so one value covers both.
3. Create `android/key.properties` (never commit or archive it):
   ```
   storeFile=/absolute/path/mufasa-signing.jks
   storePasswordFile=/absolute/path/mufasa-signing.pass
   keyAlias=androiddebugkey
   ```
4. `android/app/build.gradle.kts` uses that signing config when `key.properties` exists and
   falls back to the debug keystore when it does not.

Expected certificate SHA-256 for every build that must update in place:
`b8b5229441710db2172ca84e5cc686201bc1aeba00ee8b1a26fe328efc17e2a5`.

## Data and privacy

- All data is local (sqflite database `sahha.db` plus shared preferences). No accounts, no server.
- The Gemini key used for photo estimation is typed by the user in Settings and stored in
  device preferences; it is not in the source.
- Barcode lookups go to Open Food Facts, which needs no key.

## Known caveats at v0.9.0

- Open Food Facts coverage for Egyptian supermarket products is patchy; the manual entry
  path exists for that reason.
- The camera path (barcode scanning) has not been exercised on a real device.
- The APK ships arm64 only.
- Screenshot tests render with substitute fonts, so their letter shapes differ slightly from
  the device.
