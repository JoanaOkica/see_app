plugins {
    id("com.android.application")
    id("org.jetbrains.kotlin.android")
}

android {
    namespace = "coach.aiming.camera"
    compileSdk = 34

    defaultConfig {
        applicationId = "coach.aiming.camera"
        minSdk = 26
        targetSdk = 34
        versionCode = 1
        versionName = "1.0"
        testInstrumentationRunner = "androidx.test.runner.AndroidJUnitRunner"
    }

    // This project keeps sources grouped by domain (vision/, audio/, capture/…)
    // and tests grouped by kind (unit/, security/, accessibility/), which are
    // non-default locations, so wire them explicitly.
    sourceSets {
        getByName("main").java.srcDirs("src/main/kotlin")
        getByName("test").java.srcDirs(
            "src/test/unit", "src/test/security", "src/test/accessibility"
        )
    }

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }
    kotlinOptions { jvmTarget = "17" }
    buildFeatures { compose = false }
}

dependencies {
    // Camera & on-device vision (offline)
    implementation("androidx.camera:camera-camera2:1.3.4")
    implementation("androidx.camera:camera-lifecycle:1.3.4")
    implementation("androidx.camera:camera-view:1.3.4")
    implementation("com.google.mlkit:object-detection:17.0.2")
    implementation("androidx.exifinterface:exifinterface:1.3.7")

    // JVM unit / security / accessibility-logic tests
    testImplementation("junit:junit:4.13.2")

    // Instrumented TalkBack accessibility tests (androidTest)
    androidTestImplementation("androidx.test.ext:junit:1.2.1")
    androidTestImplementation("androidx.test.espresso:espresso-core:3.6.1")
    androidTestImplementation("androidx.test.espresso:espresso-accessibility:3.6.1")
    androidTestImplementation("androidx.test.uiautomator:uiautomator:2.3.0")
}
