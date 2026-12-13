plugins {
    id("com.android.application")
    id("dev.flutter.flutter-gradle-plugin")
}

val yandexClient = providers.environmentVariable("YANDEX_CLIENT_ID").orNull.orEmpty().trim()
require(yandexClient.isEmpty() || yandexClient.matches(Regex("[a-z0-9]{32}"))) { "Invalid YANDEX_CLIENT_ID" }

android {
    namespace = "app.svoido.android"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        applicationId = "app.svoido.android"
        manifestPlaceholders["YANDEX_CLIENT_ID"] = yandexClient.ifEmpty { "disabled" }
        testInstrumentationRunner = "androidx.test.runner.AndroidJUnitRunner"
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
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

dependencies {
    implementation("androidx.work:work-runtime:2.10.1")
    implementation("com.yandex.android:authsdk:3.1.3")
    // LoginSDK references Parcelize but does not declare its runtime for R8.
    implementation("org.jetbrains.kotlin:kotlin-parcelize-runtime:2.4.20")
    // The test runner and the tested app must use Flutter’s same AndroidX versions.
    androidTestImplementation(project(":integration_test"))
}
