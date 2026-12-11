plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

val releaseValues = listOf("SCENT_KEYSTORE", "SCENT_STORE_PASSWORD", "SCENT_KEY_ALIAS", "SCENT_KEY_PASSWORD").associateWith { System.getenv(it) }
val signingAvailable = releaseValues.values.all { !it.isNullOrBlank() }
if (gradle.startParameter.taskNames.any { it.contains("release", ignoreCase = true) } && !signingAvailable) {
    throw GradleException("Scent Cue release requires SCENT_KEYSTORE, SCENT_STORE_PASSWORD, SCENT_KEY_ALIAS and SCENT_KEY_PASSWORD. Debug signing is not allowed.")
}
android {
    namespace = "pt.acorde.acorde"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        // TODO: Specify your own unique Application ID (https://developer.android.com/studio/build/application-id.html).
        applicationId = "pt.acorde.acorde"
        // You can update the following values to match your application needs.
        // For more information, see: https://flutter.dev/to/review-gradle-config.
        minSdk = maxOf(24, flutter.minSdkVersion)
        targetSdk = maxOf(36, flutter.targetSdkVersion)
        // Uses the version code from pubspec.yaml. When using split APKs, 1000 * ABI_VERSION
        // is added automatically by Flutter. (https://developer.android.com/studio/build/configure-apk-splits#configure-APK-versions)
        // You can force using the value of versionCode by specifying the `-P force-version-code-ignoring-abi=true`
        // flag during build.
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    signingConfigs {
        if (signingAvailable) {
            create("production") {
                storeFile = file(releaseValues.getValue("SCENT_KEYSTORE")!!)
                storePassword = releaseValues.getValue("SCENT_STORE_PASSWORD")
                keyAlias = releaseValues.getValue("SCENT_KEY_ALIAS")
                keyPassword = releaseValues.getValue("SCENT_KEY_PASSWORD")
            }
        }
    }
    buildTypes {
        release {
            if (signingAvailable) signingConfig = signingConfigs.getByName("production")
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
