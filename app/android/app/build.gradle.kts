import java.io.FileInputStream
import java.util.Properties

plugins {
    id("com.android.application")
    id("kotlin-android")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

// Firma de release: las llaves viven fuera del repositorio (android/key.properties).
val archivoLlaves = rootProject.file("key.properties")
val llaves = Properties()
if (archivoLlaves.exists()) {
    FileInputStream(archivoLlaves).use { llaves.load(it) }
} else if (gradle.startParameter.taskNames.any { it.contains("release", ignoreCase = true) }) {
    throw GradleException(
        "Falta app/android/key.properties. Copia key.properties.example y completa las llaves de firma."
    )
}

android {
    namespace = "com.gestionactivos.gestion_activos"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    kotlinOptions {
        jvmTarget = JavaVersion.VERSION_17.toString()
    }

    defaultConfig {
        applicationId = "com.gestionactivos.gestion_activos"
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    signingConfigs {
        create("release") {
            if (archivoLlaves.exists()) {
                keyAlias = llaves["keyAlias"] as String
                keyPassword = llaves["keyPassword"] as String
                storeFile = file(llaves["storeFile"] as String)
                storePassword = llaves["storePassword"] as String
            }
        }
    }

    buildTypes {
        release {
            if (archivoLlaves.exists()) {
                signingConfig = signingConfigs.getByName("release")
            }
        }
    }
}

flutter {
    source = "../.."
}
