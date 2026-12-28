import java.util.Base64
import java.util.Properties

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

// The key the stores know this app by. See docs/RELEASE.md. Never in the repository.
val uploadKey = Properties().apply {
    rootProject.file("key.properties").takeIf { it.exists() }?.reader()?.use { load(it) }
}

android {
    namespace = "com.alzahraa.masjid_parents"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    // For the `resValue` below, which newer Android plugins leave off.
    buildFeatures {
        resValues = true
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

    signingConfigs {
        if (uploadKey.isNotEmpty()) {
            create("upload") {
                storeFile = file(uploadKey.getProperty("storeFile"))
                storePassword = uploadKey.getProperty("storePassword")
                keyAlias = uploadKey.getProperty("keyAlias")
                keyPassword = uploadKey.getProperty("keyPassword")
            }
        }
    }

    buildTypes {
        release {
            // Without the key a release still builds, for trying it on a phone.
            // The stores refuse one signed with the debug key.
            signingConfig = signingConfigs.findByName("upload") ?: signingConfigs.getByName("debug")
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
