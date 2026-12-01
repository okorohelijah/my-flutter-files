plugins {
    id("com.android.application") version "9.3.1"
}

android {
    namespace = "dev.flutter.check.copier"
    compileSdk = 36

    defaultConfig {
        applicationId = "dev.flutter.check.copier"
        minSdk = 26
        targetSdk = 36
        versionCode = 1
        versionName = "1.0"
    }

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }
}
