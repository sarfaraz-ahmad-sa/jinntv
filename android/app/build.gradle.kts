plugins {
    id("com.android.application")
    id("org.jetbrains.kotlin.android")
    id("dev.flutter.flutter-gradle-plugin")
    id("com.google.gms.google-services") // ✅ MUST (Firebase/Google Sign-In)
}

android {
    namespace = "com.cartzlinkv2.jinntv"  // ✅ your package/namespace
    compileSdk = flutter.compileSdkVersion

    defaultConfig {
        applicationId = "com.cartzlinkv2.jinntv" // ✅ must match Firebase Android app
        minSdk = flutter.minSdkVersion                               // ✅ important for firebase auth/sign-in
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    // If you have signing configs for release later, keep them.
    // signingConfigs { ... }

    buildTypes {
        release {
            // For now debug signing ok (later use your keystore)
            signingConfig = signingConfigs.getByName("debug")
        }
    }

    // Optional but safe
    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    kotlinOptions {
        jvmTarget = "17"
    }
}

flutter {
    source = "../.."
}

dependencies {
    // Usually Flutter handles Firebase via plugins, you can keep empty
}
