import java.io.File
import java.util.Properties

plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

// Firebase config is per clinic and not committed: apply the plugin only when
// the clinic's google-services.json is present (CI injects it from a secret).
if (file("google-services.json").exists()) {
    apply(plugin = "com.google.gms.google-services")
}

// Release signing: the upload keystore and its passwords are CI secrets, and CI
// writes android/key.properties from them before the build. With no
// key.properties at all the release build uses the debug key, so a plain local
// `flutter build apk --release` still works. A key.properties that is there but
// cannot find its keystore is an error instead: falling back to the debug key
// would produce a release APK that cannot replace an upload-key install.
val keystorePropertiesFile = rootProject.file("key.properties")
val hasKeystoreProperties = keystorePropertiesFile.exists()
val keystoreProperties = Properties()
if (hasKeystoreProperties) {
    keystorePropertiesFile.inputStream().use { stream -> keystoreProperties.load(stream) }
}

// The storeFile in key.properties may be absolute or relative to android/.
val releaseStoreFile: File? = if (!hasKeystoreProperties) {
    null
} else {
    val storePath = keystoreProperties.getProperty("storeFile")?.trim().orEmpty()
    if (storePath.isEmpty()) {
        throw GradleException("android/key.properties exists but has no storeFile entry.")
    }
    listOf(rootProject.file(storePath), file(storePath)).firstOrNull { it.exists() }
        ?: throw GradleException(
            "android/key.properties points at the keystore '$storePath', which does not exist " +
                "(looked in ${rootProject.projectDir} and ${projectDir}). The upload keystore is a CI " +
                "secret; the release build refuses to fall back to the debug key when key.properties is present.",
        )
}

android {
    namespace = "com.drbooking.app"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        applicationId = "com.drbooking.app"
        // You can update the following values to match your application needs.
        // For more information, see: https://flutter.dev/to/review-gradle-config.
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        // Uses the version code from pubspec.yaml. When using split APKs, 1000 * ABI_VERSION
        // is added automatically by Flutter. (https://developer.android.com/studio/build/configure-apk-splits#configure-APK-versions)
        // You can force using the value of versionCode by specifying the `-P force-version-code-ignoring-abi=true`
        // flag during build.
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    // dev and prod installs coexist: com.drbooking.app.dev / com.drbooking.app.
    flavorDimensions += "env"
    productFlavors {
        create("dev") {
            dimension = "env"
            applicationIdSuffix = ".dev"
            manifestPlaceholders["appName"] = "Dr-booking Dev"
        }
        create("prod") {
            dimension = "env"
            manifestPlaceholders["appName"] = "Dr-booking"
        }
    }

    // Created only when key.properties exists, so a build without the upload key
    // never refers to a half-filled signing config.
    signingConfigs {
        if (releaseStoreFile != null) {
            create("release") {
                storeFile = releaseStoreFile
                storeType = keystoreProperties.getProperty("storeType") ?: "JKS"
                storePassword = keystoreProperties.getProperty("storePassword")
                keyAlias = keystoreProperties.getProperty("keyAlias")
                keyPassword = keystoreProperties.getProperty("keyPassword")
            }
        }
    }

    buildTypes {
        release {
            // The upload key whenever key.properties is present (CI writes it from
            // secrets, and a missing keystore fails the build); the debug key only
            // when there is no key.properties, so `flutter run --release` works.
            signingConfig = if (releaseStoreFile != null) {
                signingConfigs.getByName("release")
            } else {
                signingConfigs.getByName("debug")
            }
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
