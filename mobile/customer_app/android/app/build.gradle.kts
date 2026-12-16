import java.util.Base64
import java.util.Properties

plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

// Values from --dart-define-from-file (mobile/config/*.json), so native code and Dart share one configuration file.
val defines: Map<String, String> = (findProperty("dart-defines") as String?).orEmpty()
    .split(",").filter { it.isNotBlank() }
    .associate { String(Base64.getDecoder().decode(it)).let { d -> d.substringBefore("=") to d.substringAfter("=", "") } }

// android/key.properties is created once per machine and never committed. Without it the app is signed with the debug key.
val keyFile = rootProject.file("key.properties")
val keys = Properties().apply { if (keyFile.exists()) keyFile.inputStream().use { load(it) } }

android {
    namespace = "ly.rabbish.rabbish_customer"
    compileSdk = 37 // androidx.core 1.19 needs it; targetSdk stays with Flutter
    ndkVersion = flutter.ndkVersion

    compileOptions {
        isCoreLibraryDesugaringEnabled = true // scheduled notifications on older phones
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    buildFeatures {
        resValues = true
    }

    defaultConfig {
        applicationId = "ly.rabbish.rabbish_customer"
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName

        // Plain http is only for demo builds, which can be pointed at a test server on the local network.
        val api = defines["API_URL"].orEmpty()
        manifestPlaceholders["cleartext"] = (api.isEmpty() || api.startsWith("http://")).toString()

        // Lets Firebase start with the process, before Dart runs, so messages arrive when the app is closed.
        mapOf(
            "google_app_id" to defines["FIREBASE_ANDROID_APP_ID_CUSTOMER"],
            "google_api_key" to defines["FIREBASE_API_KEY"],
            "gcm_defaultSenderId" to defines["FIREBASE_SENDER_ID"],
            "project_id" to defines["FIREBASE_PROJECT_ID"],
        ).forEach { (name, value) -> if (!value.isNullOrEmpty()) resValue("string", name, value) }
    }

    signingConfigs {
        if (keyFile.exists()) create("release") {
            storeFile = rootProject.file(keys.getProperty("storeFile"))
            storePassword = keys.getProperty("storePassword")
            keyAlias = keys.getProperty("keyAlias")
            keyPassword = keys.getProperty("keyPassword")
        }
    }

    buildTypes {
        release {
            signingConfig = signingConfigs.getByName(if (keyFile.exists()) "release" else "debug")
        }
    }

    // Phones are ARM. Plugins also ship x86 libraries, which without Flutter's own x86 library would crash the app.
    packaging {
        jniLibs.excludes += listOf("lib/x86/**", "lib/x86_64/**")
    }

    // Android lint for API 37 calls Java 21 methods and crashes on JDK 17. `flutter analyze` covers the code;
    // remove this block once the build machine runs JDK 21 or newer.
    lint {
        checkReleaseBuilds = false
    }
}

kotlin {
    compilerOptions {
        jvmTarget = org.jetbrains.kotlin.gradle.dsl.JvmTarget.JVM_17
    }
}

dependencies {
    coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.1.5")
}

flutter {
    source = "../.."
}
