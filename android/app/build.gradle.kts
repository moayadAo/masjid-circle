import java.util.Base64

plugins {
    id("com.android.application")
    id("kotlin-android")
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
    namespace = "com.alzahraa.masjidteachers"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    kotlinOptions {
        jvmTarget = JavaVersion.VERSION_17.toString()
    }

    defaultConfig {
        // Final once the app is in a store.
        applicationId = "com.alzahraa.masjidteachers"
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName

        // A test build is a separate app, installed next to the real one.
        manifestPlaceholders["appLabel"] = if (isProduction) "أثر" else "أثر تجريبي"
        if (!isProduction) applicationIdSuffix = ".${dartDefines["APP_ENV"]}"

        // What `google-services.json` would add. Android reads it to show a
        // notification while the app is closed, before any Dart code runs.
        mapOf(
            "project_id" to "FIREBASE_PROJECT_ID",
            "gcm_defaultSenderId" to "FIREBASE_SENDER_ID",
            "google_api_key" to "FIREBASE_ANDROID_API_KEY",
            "google_app_id" to "FIREBASE_ANDROID_APP_ID",
        ).forEach { (resource, setting) ->
            dartDefines[setting]?.takeIf { it.isNotBlank() }?.let { resValue("string", resource, it) }
        }
    }

    buildTypes {
        release {
            // TODO: Add your own signing config for the release build.
            // Signing with the debug keys for now, so `flutter run --release` works.
            signingConfig = signingConfigs.getByName("debug")
        }
    }
}

flutter {
    source = "../.."
}
