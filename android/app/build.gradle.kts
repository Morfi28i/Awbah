plugins {
    id("com.android.application")
    id("dev.flutter.flutter-gradle-plugin")
}

android {
    // Lint's release check crashes on this toolchain (a detector error, not a code issue); skip it.
    lint {
        checkReleaseBuilds = false
        abortOnError = false
    }

    namespace = "app.sakina.app"
    compileSdk = maxOf(flutter.compileSdkVersion, 37)
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
        // flutter_local_notifications needs java.time on older Android
        isCoreLibraryDesugaringEnabled = true
    }

    defaultConfig {
        applicationId = "app.sakina.app"
        minSdk = maxOf(flutter.minSdkVersion, 26)
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    // Keep the legacy installation upgradeable while building the new AWBAH
    // identity side by side. Each build uses a matching Dart update channel.
    flavorDimensions += "releaseTrack"
    productFlavors {
        create("legacy") {
            dimension = "releaseTrack"
            applicationId = "app.sakina.app"
            versionName = "1.2.1.1"
            versionCode = 19
        }
        create("awbah") {
            dimension = "releaseTrack"
            applicationId = "app.awbah.app"
            // The canonical track's version is supplied by the release tag so
            // later AWBAH releases can advance without editing the flavor.
        }
    }

    // Reuse the existing signing key so v1.2.1 remains installable over v1.2.0.
    val sharedKey = rootProject.file("../keys/sakina-debug.keystore")
    signingConfigs {
        if (sharedKey.exists()) {
            create("sakina") {
                storeFile = sharedKey
                storePassword = "android"
                keyAlias = "androiddebugkey"
                keyPassword = "android"
            }
        }
    }

    // T-51: the tajweed engine (ONNX Runtime) adds ~84 MB of native code for the three ABIs.
    // Stored compressed they take ~61 MB less in the APK (GitHub's 100 MB limit, users' data
    // plans); Android extracts them once at install.
    packaging {
        jniLibs {
            useLegacyPackaging = true
        }
    }

    buildTypes {
        release {
            signingConfig = if (sharedKey.exists()) signingConfigs.getByName("sakina") else signingConfigs.getByName("debug")
            // T-07: R8 shrinks/obfuscates code. Resources stay (raw sounds are looked up by name at runtime).
            isMinifyEnabled = true
            isShrinkResources = false
            proguardFiles(getDefaultProguardFile("proguard-android-optimize.txt"), "proguard-rules.pro")
        }
    }
}

kotlin {
    compilerOptions {
        jvmTarget = org.jetbrains.kotlin.gradle.dsl.JvmTarget.JVM_17
    }
}

dependencies {
    coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.1.5")
    // phone ⇄ watch (Wearable Data Layer)
    implementation("com.google.android.gms:play-services-wearable:20.0.1")
}

flutter {
    source = "../.."
}
