import java.util.Base64
import java.util.Properties

plugins {
    id("com.android.application")
    id("kotlin-android")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

// The app's base identity. `scripts/rename.mjs` rewrites these two values.
val baseApplicationId = "com.quanbyit.turbotemplate"
val baseAppName = "Turbo Template"

// Values from `--dart-define-from-file=config/<env>.json`. The Flutter tool
// passes defines to Gradle only as `-Pdart-defines`, a comma-separated list
// of base64 `KEY=value` pairs. See config/README.md.
val dartDefines: Map<String, String> =
    (project.findProperty("dart-defines") as String?)
        ?.split(",")
        ?.filter { it.isNotEmpty() }
        ?.map { String(Base64.getDecoder().decode(it), Charsets.UTF_8) }
        ?.mapNotNull { pair ->
            val i = pair.indexOf('=')
            if (i > 0) pair.substring(0, i) to pair.substring(i + 1) else null
        }
        ?.toMap()
        ?: emptyMap()

android {
    // Kept in step with applicationId below; see the warning there. Never
    // suffixed: the Kotlin package and R class stay the same in every
    // environment.
    namespace = baseApplicationId
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    buildFeatures {
        resValues = true
    }

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_11
        targetCompatibility = JavaVersion.VERSION_11
    }

    kotlinOptions {
        jvmTarget = JavaVersion.VERSION_11.toString()
    }

    defaultConfig {
        // Use a real, unique application id.
        //
        // It was `com.example.mobile`, the Android sample namespace, which Play
        // rejects and which any other app could also claim.
        //
        // WARNING: this value CANNOT be changed after the first store publish.
        // Changing it produces a different app: existing installs never receive
        // the update, and the old id can never be reused. Decide it once.
        //
        // APP_ID_SUFFIX (".dev", ".staging") lets each environment install
        // beside the store app. prod has none; AppConfig refuses one.
        applicationId = baseApplicationId + (dartDefines["APP_ID_SUFFIX"] ?: "")
        // Launcher label, read by the manifest as @string/app_name.
        resValue("string", "app_name", dartDefines["APP_NAME"]?.ifEmpty { null } ?: baseAppName)
        // Host whose https links open the app (password reset, email
        // verification); see config/README.md. Unset, the filter names a
        // reserved .invalid host that never resolves, so no link matches.
        manifestPlaceholders["deepLinkHost"] =
            dartDefines["DEEP_LINK_HOST"]?.ifEmpty { null } ?: "app-links-off.invalid"
        // You can update the following values to match your application needs.
        // For more information, see: https://flutter.dev/to/review-gradle-config.
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    signingConfigs {
        create("release") {
            // Real signing material is never committed.
            //
            // Release builds were signed with the DEBUG keystore, whose key is
            // shipped with the Android SDK and identical on every machine.
            // Anyone could produce a build the device would accept as an
            // update to this app.
            //
            // Values come from android/key.properties (gitignored) or, in CI,
            // from the environment. Both are absent on a fresh clone, and the
            // block below leaves the config unsigned rather than silently
            // falling back to debug keys.
            val keyProps = Properties()
            val keyPropsFile = rootProject.file("key.properties")
            if (keyPropsFile.exists()) {
                keyPropsFile.inputStream().use { keyProps.load(it) }
            }

            val storePath = keyProps.getProperty("storeFile")
                ?: System.getenv("ANDROID_KEYSTORE_PATH")
            val storePass = keyProps.getProperty("storePassword")
                ?: System.getenv("ANDROID_KEYSTORE_PASSWORD")
            val alias = keyProps.getProperty("keyAlias")
                ?: System.getenv("ANDROID_KEY_ALIAS")
            val aliasPass = keyProps.getProperty("keyPassword")
                ?: System.getenv("ANDROID_KEY_PASSWORD")

            if (storePath != null && storePass != null && alias != null && aliasPass != null) {
                storeFile = file(storePath)
                storePassword = storePass
                keyAlias = alias
                keyPassword = aliasPass
            }
        }
    }

    buildTypes {
        release {
            // Signed with the release config when keystore material is
            // present. When it is absent the build fails rather than emitting
            // a debug-signed release — see the check below.
            signingConfig = signingConfigs.getByName("release")
        }
    }
}

// Fail the build rather than ship a release nobody can update.
// Without this, an absent keystore produces an unsigned or debug-signed APK
// that installs fine locally and is rejected — or worse, silently accepted —
// downstream.
tasks.whenTaskAdded {
    if (name.contains("assembleRelease") || name.contains("bundleRelease")) {
        doFirst {
            val cfg = android.signingConfigs.getByName("release")
            if (cfg.storeFile == null) {
                throw GradleException(
                    "Release signing is not configured. Provide android/key.properties " +
                        "(storeFile, storePassword, keyAlias, keyPassword) or the " +
                        "ANDROID_KEYSTORE_PATH / ANDROID_KEYSTORE_PASSWORD / " +
                        "ANDROID_KEY_ALIAS / ANDROID_KEY_PASSWORD environment variables. " +
                        "Never commit the keystore or its passwords."
                )
            }
        }
    }
}

flutter {
    source = "../.."
}
