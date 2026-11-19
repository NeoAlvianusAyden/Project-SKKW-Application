plugins {
    id("com.android.application")
    id("kotlin-android")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

android {
    namespace = "com.example.apk_warga"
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
        // TODO: Specify your own unique Application ID (https://developer.android.com/studio/build/application-id.html).
        applicationId = "com.example.apk_warga"
        // You can update the following values to match your application needs.
        // For more information, see: https://flutter.dev/to/review-gradle-config.
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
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

// Pengembangan: teruskan port 8000 HP → laptop lewat USB (adb reverse) setiap build debug,
// supaya `flutter run` cukup tanpa --dart-define (API default Android = 127.0.0.1:8000).
// Gagal (mis. tidak ada HP tersambung / lebih dari satu perangkat) tidak menggagalkan build.
val adbReverse by tasks.registering(Exec::class) {
    executable(androidComponents.sdkComponents.adb.get().asFile)
    args("reverse", "tcp:8000", "tcp:8000")
    isIgnoreExitValue = true
}
tasks.matching { it.name == "assembleDebug" }.configureEach { finalizedBy(adbReverse) }
