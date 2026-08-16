import java.util.Properties
import java.io.FileInputStream

plugins {
    id("com.android.application")
    id("dev.flutter.flutter-gradle-plugin")
}

val keystoreProperties = Properties()
val keystorePropertiesFile = rootProject.file("key.properties")

if (keystorePropertiesFile.exists()) {
    keystoreProperties.load(FileInputStream(keystorePropertiesFile))
}

// Treat key.properties as absent unless all four required keys are present,
// so a malformed/partial config never breaks debug builds or CI.
val keystoreStoreFile = keystoreProperties["storeFile"]?.toString()
val keystoreStorePassword = keystoreProperties["storePassword"]?.toString()
val keystoreKeyAlias = keystoreProperties["keyAlias"]?.toString()
val keystoreKeyPassword = keystoreProperties["keyPassword"]?.toString()
val keystorePropertiesExists = keystoreStoreFile != null &&
    keystoreStorePassword != null &&
    keystoreKeyAlias != null &&
    keystoreKeyPassword != null

android {
    namespace = "com.procrastinationtracker.activity_tracker"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        isCoreLibraryDesugaringEnabled = true
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        applicationId = "com.procrastinationtracker.activity_tracker"
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
        multiDexEnabled = true
    }

    signingConfigs {
        create("release") {
            if (keystorePropertiesExists) {
                keyAlias = keystoreKeyAlias!!
                keyPassword = keystoreKeyPassword!!
                storeFile = file(keystoreStoreFile!!)
                storePassword = keystoreStorePassword!!
            }
        }
    }

    buildTypes {
        release {
            // Sign with key.properties when present; otherwise fall back to
            // the debug key so `flutter build apk --release` still works
            // out of the box (e.g. for local testing). Replace key.properties
            // with a real release keystore before publishing.
            signingConfig = if (keystorePropertiesExists) {
                signingConfigs.getByName("release")
            } else {
                signingConfigs.getByName("debug")
            }
        }
    }
}

dependencies {
    coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.1.4")
}

kotlin {
    compilerOptions {
        jvmTarget = org.jetbrains.kotlin.gradle.dsl.JvmTarget.JVM_17
    }
}

flutter {
    source = "../.."
}
