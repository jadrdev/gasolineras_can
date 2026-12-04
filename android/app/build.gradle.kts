import java.util.Properties

plugins {
    id("com.android.application")
    // START: FlutterFire Configuration
    id("com.google.gms.google-services")
    // END: FlutterFire Configuration
    id("kotlin-android")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

android {
    namespace = "com.jadrdev.gasolinera"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = "28.2.13676358"

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
        // Enable core library desugaring for flutter_local_notifications
        isCoreLibraryDesugaringEnabled = true
    }

    // AGP 9 deja fuera de los APK/AAB los assets que empiezan por punto
    // (patrón «.*»), y la app lee .env al arrancar: sin él se queda en negro.
    // Es la lista por defecto de aapt sin «.*».
    androidResources {
        ignoreAssetsPattern =
            "!.svn:!.git:!.ds_store:!*.scc:<dir>_*:!CVS:!thumbs.db:!picasa.ini:!*~"
    }

    packaging {
        // Keep native libraries uncompressed so they can be mmapped with
        // 16 kB page size alignment on Android 15+ devices.
        jniLibs {
            useLegacyPackaging = false
        }
    }

    defaultConfig {
        applicationId = "com.jadrdev.gasolinera"
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName

        // Required for flutter_local_notifications
        multiDexEnabled = true

        // Provide MAPS_API_KEY from android/local.properties (preferred)
        val localProps = Properties()
        val localPropsFile = rootProject.file("local.properties")
        if (localPropsFile.exists()) {
            localPropsFile.inputStream().use { localProps.load(it) }
        }
        manifestPlaceholders["MAPS_API_KEY"] =
            (localProps.getProperty("MAPS_API_KEY")
                ?: project.findProperty("MAPS_API_KEY")?.toString()
                ?: "")
    }

    buildTypes {
        release {
            isDebuggable = false
            isMinifyEnabled = true
            isShrinkResources = true

            proguardFiles(
                getDefaultProguardFile("proguard-android-optimize.txt"),
                "proguard-rules.pro"
            )

            // Load signing configuration from key.properties if available
            val keyPropsFile = rootProject.file("key.properties")
            if (keyPropsFile.exists()) {
                val keyProps = Properties()
                keyPropsFile.inputStream().use { keyProps.load(it) }
                val storeFilePath = keyProps.getProperty("storeFile")
                val keystoreFile = file(storeFilePath)

                if (keystoreFile.exists()) {
                    signingConfigs.create("release") {
                        storeFile = keystoreFile
                        storePassword = keyProps.getProperty("storePassword")
                        keyAlias = keyProps.getProperty("keyAlias")
                        keyPassword = keyProps.getProperty("keyPassword")
                    }
                    signingConfig = signingConfigs.getByName("release")
                } else {
                    signingConfig = signingConfigs.getByName("debug")
                }
            } else {
                signingConfig = signingConfigs.getByName("debug")
            }
        }
    }
}

kotlin {
    compilerOptions {
        jvmTarget.set(org.jetbrains.kotlin.gradle.dsl.JvmTarget.JVM_17)
    }
}

flutter {
    source = "../.."
}

dependencies {
    // Core library desugaring for flutter_local_notifications (v2.1.4+ required)
    coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.1.4")

    // shared_preferences_android brings DataStore 1.2.x, whose
    // libdatastore_shared_counter.so was built with NDK r20: Play Console
    // flags it as unsafe on 16 KB page devices. 1.3.0 is built with NDK r27.
    constraints {
        implementation("androidx.datastore:datastore-core-android:1.3.0") {
            because("16 KB page size support (Play Console warning)")
        }
    }
}
