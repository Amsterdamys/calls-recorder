plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

android {
    namespace = "local.recorder.callrec"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    buildFeatures {
        buildConfig = true
    }

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        // TODO: Specify your own unique Application ID (https://developer.android.com/studio/build/application-id.html).
        applicationId = "local.recorder.callrec"
        // You can update the following values to match your application needs.
        // For more information, see: https://flutter.dev/to/review-gradle-config.
        minSdk = 31
        targetSdk = 34
        buildConfigField("long", "BUILD_TIME", "${System.currentTimeMillis()}L")
        // Uses the version code from pubspec.yaml. When using split APKs, 1000 * ABI_VERSION
        // is added automatically by Flutter. (https://developer.android.com/studio/build/configure-apk-splits#configure-APK-versions)
        // You can force using the value of versionCode by specifying the `-P force-version-code-ignoring-abi=true`
        // flag during build.
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    buildTypes {
        release {
            // TODO: Add your own signing config for the release build.
            // Signing with the debug keys for now, so `flutter run --release` works.
            signingConfig = signingConfigs.getByName("debug")
            // Unused code is removed (most of it is in the cryptography and player libraries),
            // names are left as they are. What must stay is listed in proguard-rules.pro.
            isMinifyEnabled = true
            isShrinkResources = false
            proguardFiles(getDefaultProguardFile("proguard-android-optimize.txt"), "proguard-rules.pro")
        }
    }
}

// The release APK is built for 64-bit ARM phones only. The TLS library brings native code for
// three other processors, which would ride along unused.
androidComponents {
    onVariants(selector().withBuildType("release")) { variant ->
        variant.packaging.jniLibs.excludes.addAll("lib/x86/**", "lib/x86_64/**", "lib/armeabi-v7a/**")
        // The APK is passed around as a file, so its size counts: the native libraries (the
        // speech library alone is 29 MB) are compressed inside it and unpacked at install.
        variant.packaging.jniLibs.useLegacyPackaging.set(true)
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
    // The app's own ADB client: pairs with Wireless debugging and starts the recording helper.
    implementation("com.github.MuntashirAkon:libadb-android:3.1.1")
    implementation("org.conscrypt:conscrypt-android:2.5.3")
    implementation("org.bouncycastle:bcprov-jdk15to18:1.87")
    implementation("org.bouncycastle:bcpkix-jdk15to18:1.87")
    // Speech recognition for the transcripts, on the phone itself: sherpa-onnx 2.0.4 from its
    // GitHub release, cut down to the 64-bit ARM libraries (sha256 of the full file:
    // 1a0408dd0b315e20c2f7a340476c56e5581e923f44e0dc38e9f7750640905efc).
    implementation(files("libs/sherpa-onnx-2.0.4-arm64.aar"))
    // Runs the language model that writes the notes of a call, on the phone itself (Apache-2.0).
    implementation("com.google.ai.edge.litertlm:litertlm-android:0.21.0")
    testImplementation("junit:junit:4.13.2")
    // The real one: the Android library that unit tests see has it as an empty shell.
    testImplementation("org.json:json:20240303")
}
