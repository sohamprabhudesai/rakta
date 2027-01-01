plugins {
    id("com.android.application")
}

android {
    namespace = "io.github.sohamprabhudesai.rakta"
    compileSdk = 36
    buildToolsVersion = "36.0.0"

    defaultConfig {
        applicationId = "io.github.sohamprabhudesai.rakta"
        minSdk = 34
        targetSdk = 36
        versionCode = 1
        versionName = "0.0.0"
        ndk { abiFilters += "arm64-v8a" }
    }

    sourceSets.named("main") {
        java.directories += "build/staged/java"
        assets.directories += "build/staged/assets"
        jniLibs.directories += "build/staged/jniLibs"
    }

    androidResources { noCompress += listOf("tzf", "onnx", "wav", "ttf") }

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }
}
