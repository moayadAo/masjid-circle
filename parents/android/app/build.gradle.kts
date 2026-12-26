import java.util.Base64

plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

// `--dart-define` values reach Gradle as a comma-separated list in base64.
val dartDefines: Map<String, String> =
    (project.findProperty("dart-defines") as String? ?: "")
        .split(",")
        .filter { it.isNotBlank() }
        .map { String(Base64.getDecoder().decode(it)) }
        .associate { it.substringBefore("=") to it.substringAfter("=", "") }
val isProduction = (dartDefines["APP_ENV"] ?: "production") == "production"

android {
    namespace = "com.alzahraa.masjid_parents"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        // Final once the app is in a store.
        applicationId = "com.alzahraa.masjidparents"
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName

        // A test build is a separate app, installed next to the real one.
        manifestPlaceholders["appLabel"] = if (isProduction) "أثر الأهالي" else "أثر الأهالي تجريبي"
        if (!isProduction) applicationIdSuffix = ".${dartDefines["APP_ENV"]}"
    }

    buildTypes {
        release {
            // TODO: Add your own signing config for the release build.
            // Signing with the debug keys for now, so `flutter run --release` works.
            signingConfig = signingConfigs.getByName("debug")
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
