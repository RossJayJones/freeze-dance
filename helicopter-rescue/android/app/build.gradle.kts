plugins {
    id("com.android.application")
    id("org.jetbrains.kotlin.android")
}

android {
    namespace = "com.helicopterrescue.tv"
    compileSdk = 35

    defaultConfig {
        applicationId = "com.helicopterrescue.tv"
        minSdk = 24
        targetSdk = 35
        versionCode = 1
        versionName = "0.1"
    }

    // The game itself lives in ../../web and is packed into the app as-is.
    sourceSets["main"].assets.srcDirs("../../web")
    // The shared Funny Monkey splash (shared/funny-monkey/android-res), so every game has the same one.
    sourceSets["main"].res.srcDirs("../../../shared/funny-monkey/android-res")

    buildTypes {
        release { isMinifyEnabled = false }
    }
    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }
    kotlinOptions { jvmTarget = "17" }
}

dependencies {
    implementation("androidx.activity:activity-ktx:1.9.3")
    implementation("androidx.webkit:webkit:1.12.1")
}
