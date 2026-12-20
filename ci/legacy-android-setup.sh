#!/usr/bin/env bash
# Rewrites the Android build files for the Flutter 3.24.5 toolchain so an APK
# with minSdk 21 can be produced. Runs only inside CI, on a fresh checkout, so
# the repository's default Android configuration stays untouched.
set -euo pipefail
cd "$(dirname "$0")/.."

# Gradle 8.7
sed -i 's#gradle-9.5.0-all.zip#gradle-8.7-all.zip#' android/gradle/wrapper/gradle-wrapper.properties

# AGP 8.1.4 + Kotlin 1.9.24
sed -i 's#id("com.android.application") version "[^"]*"#id("com.android.application") version "8.1.4"#' android/settings.gradle.kts
sed -i 's#id("org.jetbrains.kotlin.android") version "[^"]*"#id("org.jetbrains.kotlin.android") version "1.9.24"#' android/settings.gradle.kts

# Gradle properties without the AGP 9 / Kotlin 2 flags
cat > android/gradle.properties <<'EOF'
org.gradle.jvmargs=-Xmx4g -XX:MaxMetaspaceSize=1g -Dfile.encoding=UTF-8
org.gradle.parallel=false
org.gradle.daemon=false
org.gradle.workers.max=1
kotlin.compiler.execution.strategy=in-process
android.useAndroidX=true
android.enableJetifier=false
EOF

# App module: pinned SDK levels, JAR+APK signing, compressed native libraries
cat > android/app/build.gradle.kts <<'EOF'
plugins {
    id("com.android.application")
    id("kotlin-android")
    id("dev.flutter.flutter-gradle-plugin")
}

android {
    namespace = "com.tamreedy.tamreedy"
    compileSdk = 34

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    kotlinOptions {
        jvmTarget = "17"
    }

    defaultConfig {
        applicationId = "com.tamreedy.tamreedy"
        minSdk = 21
        targetSdk = 34
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    // Real release key, supplied by the CI secrets. Never the Android debug key.
    signingConfigs {
        create("release") {
            storeFile = file(System.getenv("KEYSTORE_PATH") ?: "release.jks")
            storePassword = System.getenv("ANDROID_KEYSTORE_PASSWORD")
            keyAlias = System.getenv("ANDROID_KEY_ALIAS")
            keyPassword = System.getenv("ANDROID_KEY_PASSWORD")
            enableV1Signing = true
            enableV2Signing = true
            enableV3Signing = true
        }
    }

    buildTypes {
        release {
            signingConfig = signingConfigs.getByName("release")
        }
    }

    // Compressed native libraries, which also sets extractNativeLibs=true.
    packaging {
        jniLibs {
            useLegacyPackaging = true
        }
    }
}

flutter {
    source = "../.."
}
EOF

# Flutter 3.24.5 ships Dart 3.5.4, and intl 0.20.x needs Dart 3.9. Flutter's
# localizations package pins intl 0.19.0 for this Flutter version.
sed -i -E 's#^(  intl:).*#\1 ^0.19.0#' pubspec.yaml

# Some plugins (app_links, pulled in by supabase_flutter) never set their own
# compileSdk and expect an old global default that AGP 8.1 does not provide,
# so pin it for every Android subproject.
if ! grep -q "compileSdkVersion(34)" android/build.gradle.kts; then
cat >> android/build.gradle.kts <<'EOF'

subprojects {
    afterEvaluate {
        val androidExtension = extensions.findByName("android")
        if (androidExtension is com.android.build.gradle.BaseExtension &&
            androidExtension.compileSdkVersion == null
        ) {
            androidExtension.compileSdkVersion(34)
        }
    }
}
EOF
fi

# Stale plugin registries from the newer Flutter version
rm -f .flutter-plugins .flutter-plugins-dependencies

echo "legacy android setup done"
grep -n 'distributionUrl' android/gradle/wrapper/gradle-wrapper.properties
grep -nE 'com.android.application|kotlin.android' android/settings.gradle.kts
