import java.util.Properties

plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

val keyPropsFile = rootProject.file("key.properties")
val keyProps = Properties().apply {
    if (keyPropsFile.exists()) keyPropsFile.inputStream().use { load(it) }
}
val hasSigningKey = keyPropsFile.exists() && keyProps.getProperty("storeFile") != null

android {
    namespace = "dev.sahha.sahha"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        // TODO: Specify your own unique Application ID (https://developer.android.com/studio/build/application-id.html).
        applicationId = "dev.sahha.sahha"
        // You can update the following values to match your application needs.
        // For more information, see: https://flutter.dev/to/review-gradle-config.
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        // Uses the version code from pubspec.yaml. When using split APKs, 1000 * ABI_VERSION
        // is added automatically by Flutter. (https://developer.android.com/studio/build/configure-apk-splits#configure-APK-versions)
        // You can force using the value of versionCode by specifying the `-P force-version-code-ignoring-abi=true`
        // flag during build.
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    lint {
        // Lint analysis crashes on some plugin sources in this toolchain and is
        // not part of the release gate; analyze/test cover the app code.
        checkReleaseBuilds = false
        abortOnError = false
    }

    packaging {
        jniLibs {
            // Compress the native libraries inside the APK instead of storing
            // them page-aligned. The engine alone is 10.8 MB uncompressed and
            // compresses to about half; Android extracts them on install.
            useLegacyPackaging = true
            // The app ships arm64 only. The scanner libraries drag in 32-bit and
            // x86_64 copies that add about 9 MB for nothing on a modern phone.
            excludes += listOf("lib/armeabi-v7a/**", "lib/x86_64/**")
        }
    }

    signingConfigs {
        if (hasSigningKey) {
            create("mufasa") {
                storeFile = file(keyProps.getProperty("storeFile"))
                storePassword =
                    File(keyProps.getProperty("storePasswordFile")).readText().trim()
                keyAlias = keyProps.getProperty("keyAlias")
                keyPassword = storePassword
            }
        }
    }

    buildTypes {
        release {
            // TODO: Add your own signing config for the release build.
            // Signing with the debug keys for now, so `flutter run --release` works.
            signingConfig = if (hasSigningKey) {
                signingConfigs.getByName("mufasa")
            } else {
                signingConfigs.getByName("debug")
            }
            // R8 off: the app is handed over as a direct download, and the
            // size is handled by packaging the native libraries compressed
            // instead, which changes nothing about how the app runs.
            isMinifyEnabled = false
            isShrinkResources = false
        }
    }
}

kotlin {
    compilerOptions {
        jvmTarget = org.jetbrains.kotlin.gradle.dsl.JvmTarget.JVM_17
    }
}

flutter {
    source = "../.."
}
