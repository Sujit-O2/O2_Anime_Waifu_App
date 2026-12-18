plugins {
    id("com.android.application")
    id("dev.flutter.flutter-gradle-plugin")
    id("com.google.gms.google-services")
    id("com.google.firebase.crashlytics")
}

android {
    namespace = "com.example.anime_waifu"
    compileSdk = 36
    ndkVersion = flutter.ndkVersion

    buildFeatures {
        buildConfig = true
    }

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
        isCoreLibraryDesugaringEnabled = true
    }

    packaging {
        resources {
            excludes += setOf(
                "META-INF/DEPENDENCIES",
                "META-INF/LICENSE",
                "META-INF/LICENSE.txt",
                "META-INF/NOTICE",
                "META-INF/NOTICE.txt",
                "META-INF/*.kotlin_module",
            )
        }
        jniLibs {
            useLegacyPackaging = false
            pickFirsts += setOf(
                "lib/x86/libc++_shared.so",
                "lib/x86_64/libc++_shared.so",
                "lib/armeabi-v7a/libc++_shared.so",
                "lib/arm64-v8a/libc++_shared.so",
            )
        }
    }

    defaultConfig {
        applicationId = "com.example.anime_waifu"
        minSdk = 24
        targetSdk = 36
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }



    buildTypes {
        debug {
            ndk {
                debugSymbolLevel = "NONE"
            }
        }
        release {
            // C70: Release builds are minified + obfuscated for security hardening
            signingConfig = signingConfigs.getByName("debug")
            isMinifyEnabled = true
            isShrinkResources = true
            proguardFiles(
                getDefaultProguardFile("proguard-android-optimize.txt"),
                "proguard-rules.pro"
            )
            ndk {
                debugSymbolLevel = "NONE"
            }
        }
    }
}

// Set Kotlin JVM target outside android block (required for AGP 9+ / Kotlin 2.x)
tasks.withType<org.jetbrains.kotlin.gradle.tasks.KotlinCompile>().configureEach {
    compilerOptions {
        jvmTarget.set(org.jetbrains.kotlin.gradle.dsl.JvmTarget.JVM_17)
    }
}

// Flutter's generated registrant currently lists the dev-only integration_test
// plugin in release builds, but the release classpath intentionally excludes it.
// Remove only that registration before release Java compilation; integration
// tests can still register it in their test builds.
tasks.configureEach {
    if (name == "compileReleaseJavaWithJavac") doFirst {
        val registrant = file("src/main/java/io/flutter/plugins/GeneratedPluginRegistrant.java")
        if (registrant.exists()) {
            val source = registrant.readText()
            val integrationTestRegistration = Regex(
                """(?s)    try \{
      flutterEngine\.getPlugins\(\)\.add\(new dev\.flutter\.plugins\.integration_test\.IntegrationTestPlugin\(\)\);
    \} catch \(Exception e\) \{
      Log\.e\(TAG, "Error registering plugin integration_test, dev\.flutter\.plugins\.integration_test\.IntegrationTestPlugin", e\);
    \}
"""
            )
            registrant.writeText(source.replace(integrationTestRegistration, ""))
        }
    }
}

// mobile_scanner: use Play Services dynamic download instead of bundled ML Kit model
project.ext.set("dev.steenbakker.mobile_scanner.useUnbundled", "true")

flutter {
    source = "../.."
}

dependencies {
    coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.1.5")
    implementation("com.microsoft.onnxruntime:onnxruntime-android:1.20.0")
    implementation("com.google.code.gson:gson:2.11.0")
    implementation("com.klinkerapps:android-smsmms:5.2.6")
}
