# ── Flutter ──────────────────────────────────────────────────────────────────
-keep class io.flutter.** { *; }
-keep class io.flutter.plugins.** { *; }
-dontwarn io.flutter.embedding.**

# android-smsmms 5.2.6 embeds stale copies of Android framework classes in
# android.net and android.provider. R8 must preserve their framework names so
# code crossing into the device's boot class path keeps a consistent type.
-keep class android.** { *; }

# ── ONNX Runtime ─────────────────────────────────────────────────────────────
# Keep ONNX Runtime JNI bridge classes so R8 doesn't strip them in release.
-keep class ai.onnxruntime.** { *; }
-keepclassmembers class ai.onnxruntime.** { *; }
-dontwarn ai.onnxruntime.**

# ── record (audio recorder) ──────────────────────────────────────────────────
-keep class com.llfbandit.record.** { *; }
-dontwarn com.llfbandit.record.**

# ── permission_handler ───────────────────────────────────────────────────────
-keep class com.baseflow.permissionhandler.** { *; }
-dontwarn com.baseflow.permissionhandler.**

# ── General JNI / native ─────────────────────────────────────────────────────
-keepclasseswithmembernames class * {
    native <methods>;
}

# ── Firebase ──────────────────────────────────────────────────────────────────
-keep class com.google.firebase.** { *; }
-dontwarn com.google.firebase.**

# ── GMS Cloud Messaging ──────────────────────────────────────────────────────
# R8 full mode mangles com.google.android.gms.cloudmessaging.zzq into a class
# that fails verification on Android 15 (VerifyError at Firebase init).
-keep class com.google.android.gms.cloudmessaging.** { *; }
-dontwarn com.google.android.gms.cloudmessaging.**

# ── Gson (used by many plugins) ───────────────────────────────────────────────
-keepattributes Signature
-keepattributes *Annotation*
-dontwarn sun.misc.**
-keep class com.google.gson.** { *; }

# ── mobile_scanner / barcode ──────────────────────────────────────────────────
-keep class com.google.mlkit.** { *; }
-dontwarn com.google.mlkit.**

# ── Kotlin coroutines ─────────────────────────────────────────────────────────
-dontwarn kotlinx.coroutines.**

# ── WorkManager ───────────────────────────────────────────────────────────────
-keep class androidx.work.** { *; }
-dontwarn androidx.work.**

# ── just_audio / audio_service ────────────────────────────────────────────────
-keep class com.ryanheise.** { *; }
-dontwarn com.ryanheise.**

# ── local_auth (biometric) ────────────────────────────────────────────────────
-keep class io.flutter.plugins.localauth.** { *; }

# ── flutter_secure_storage ────────────────────────────────────────────────────
-keep class com.it_nomads.fluttersecurestorage.** { *; }

# ── SQLite (sqflite) ──────────────────────────────────────────────────────────
-keep class com.tekartik.sqflite.** { *; }

# ── Tika (Apache) — keep large XML resource ───────────────────────────────────
-dontwarn org.apache.tika.**

# ── Encrypt / BouncyCastle ────────────────────────────────────────────────────
-keep class org.bouncycastle.** { *; }
-dontwarn org.bouncycastle.**

# ── shared_preferences (JNI native interop) ───────────────────────────────────
# The Dart side resolves SharedPreferencesApiRegistrar by class name over JNI;
# R8 renaming it makes prefs init fail at startup.
-keep class io.flutter.plugins.sharedpreferences.** { *; }

# ── gRPC (Firebase transport) ─────────────────────────────────────────────────
# R8 full mode cross-merges io.grpc classes with unrelated types, producing
# VerifyError crashes at startup (FirebaseOptions.fromResource).
-keep class io.grpc.** { *; }
-dontwarn io.grpc.**
