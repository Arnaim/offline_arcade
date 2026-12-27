plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

val previewBuild = System.getenv("ARCADE_PREVIEW") == "true"
val releaseStore = System.getenv("ARCADE_KEYSTORE_PATH")
val releasePassword = System.getenv("ARCADE_KEYSTORE_PASSWORD")
val releaseAlias = System.getenv("ARCADE_KEY_ALIAS")
val releaseKeyPassword = System.getenv("ARCADE_KEY_PASSWORD")
val hasReleaseKey = listOf(releaseStore, releasePassword, releaseAlias, releaseKeyPassword).all { !it.isNullOrBlank() }

android {
    namespace = "com.offlinearcade.offline_games"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        // TODO: Specify your own unique Application ID (https://developer.android.com/studio/build/application-id.html).
        applicationId = "com.offlinearcade.offline_games"
        if (previewBuild) applicationIdSuffix = ".preview"
        manifestPlaceholders["arcadeAppLabel"] = if (previewBuild) "Offline Arcade Preview" else "Offline Arcade"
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

    signingConfigs {
        if (hasReleaseKey) {
            create("distribution") {
                storeFile = file(releaseStore!!)
                storePassword = releasePassword
                keyAlias = releaseAlias
                keyPassword = releaseKeyPassword
            }
        }
    }

    buildTypes {
        release {
            // Preview builds are safe to install alongside the original app.
            // Production APKs require the permanent distribution key; never silently sign with a debug key.
            signingConfig = when {
                previewBuild -> signingConfigs.getByName("debug")
                hasReleaseKey -> signingConfigs.getByName("distribution")
                else -> null
            }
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
