plugins {
    id("com.android.application")
    id("dev.flutter.flutter-gradle-plugin")
}

android {
    namespace = "dev.flutter.check.checklist_app"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        applicationId = "dev.flutter.check.checklist_app"
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    flavorDimensions += "systemToolbar"
    productFlavors {
        create("optOut") {
            dimension = "systemToolbar"
            applicationIdSuffix = ".opt_out"
            manifestPlaceholders["appLabel"] = "Toolbar Check (Off)"
        }
        create("optIn") {
            dimension = "systemToolbar"
            applicationIdSuffix = ".opt_in"
            manifestPlaceholders["appLabel"] = "Toolbar Check (On)"
        }
    }

    buildTypes {
        release {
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
