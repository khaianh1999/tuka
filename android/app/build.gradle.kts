plugins {
    id("com.android.application")
    // START: FlutterFire Configuration
    id("com.google.gms.google-services")
    id("com.google.firebase.crashlytics")
    // END: FlutterFire Configuration
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

android {
    namespace = "vn.tuka.tuka"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        // TODO: Specify your own unique Application ID (https://developer.android.com/studio/build/application-id.html).
        applicationId = "vn.tuka.app"
        // You can update the following values to match your application needs.
        // For more information, see: https://flutter.dev/to/review-gradle-config.
        minSdk = 24   // FFmpeg cần tối thiểu 24
        targetSdk = flutter.targetSdkVersion
        // Uses the version code from pubspec.yaml. When using split APKs, 1000 * ABI_VERSION
        // is added automatically by Flutter. (https://developer.android.com/studio/build/configure-apk-splits#configure-APK-versions)
        // You can force using the value of versionCode by specifying the `-P force-version-code-ignoring-abi=true`
        // flag during build.
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    buildFeatures { resValues = true }   // cho phép resValue trong flavor

    flavorDimensions += "env"
    productFlavors {
        create("dev") {
            dimension = "env"; applicationIdSuffix = ".dev"; resValue("string", "app_name", "TuKA Dev")
            // AdMob App ID thử nghiệm của Google.
            manifestPlaceholders["admobAppId"] = "ca-app-pub-3940256099942544~3347511713"
        }
        create("prod") {
            dimension = "env"; resValue("string", "app_name", "TuKA")
            // AdMob App ID thật (KHÁC Ad Unit ID): truyền -PADMOB_APP_ID_ANDROID=... hoặc
            // biến môi trường ADMOB_APP_ID_ANDROID khi build. Thiếu thì dùng ID thử nghiệm.
            manifestPlaceholders["admobAppId"] =
                (project.findProperty("ADMOB_APP_ID_ANDROID") as String?)
                    ?: System.getenv("ADMOB_APP_ID_ANDROID")
                    ?: "ca-app-pub-3940256099942544~3347511713"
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

kotlin {
    compilerOptions {
        jvmTarget = org.jetbrains.kotlin.gradle.dsl.JvmTarget.JVM_17
    }
}

flutter {
    source = "../.."
}
