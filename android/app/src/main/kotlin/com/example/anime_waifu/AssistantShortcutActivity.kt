package com.example.anime_waifu

import android.app.Activity
import android.content.Intent
import android.net.Uri
import android.os.Build
import android.os.Bundle
import android.os.Handler
import android.os.Looper
import android.provider.Settings
import android.util.Log

class AssistantShortcutActivity : Activity() {
    companion object {
        private const val TAG = "AssistantShortcut"
        private const val EXPECTED_ACTION =
            "com.example.anime_waifu.ACTION_ASSISTANT_POPUP_SHORTCUT"

        // SEC-EXPORT-02: only the app itself (and the system launcher / shortcut
        // manager) may invoke this activity.  Callers with a known package are
        // allowed; anything else is denied.  The system launcher and
        // ShortcutManager deliver intents with a null/empty referrer package,
        // which is also explicitly allowed.
        private val ALLOWED_CALLER_PACKAGES = setOf(
            "com.example.anime_waifu",   // in-app deep-links
            "com.android.launcher",      // AOSP launcher
            "com.google.android.apps.nexuslauncher", // Pixel launcher
        )
    }

    private fun getCurrentWaifuName(): String {
        return try {
            val flutterPrefs = getSharedPreferences("FlutterSharedPreferences", MODE_PRIVATE)
            flutterPrefs.getString("flutter.selected_persona_v1", "Zero Two")?.replace("_", " ")
                ?.split(" ")?.joinToString(" ") { it.replaceFirstChar { c -> c.uppercase() } } ?: "Zero Two"
        } catch (_: Exception) { "Zero Two" }
    }

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)

        // SEC-EXPORT-02a: action must match exactly — checked before any other work.
        if (intent?.action != EXPECTED_ACTION) {
            Log.w(TAG, "Rejected: unexpected action=${intent?.action}")
            finish()
            return
        }

        // SEC-EXPORT-02b: validate caller package.
        // referrer is null when invoked from the system ShortcutManager — that
        // is the normal path and is intentionally allowed.
        val callerPkg = referrer?.host   // "android-app://com.example..." → host
        if (callerPkg != null && callerPkg !in ALLOWED_CALLER_PACKAGES) {
            Log.w(TAG, "Rejected: unexpected caller package=$callerPkg")
            finish()
            return
        }

        val canDraw = AssistantOverlayController.canDrawOverlays(this)
        Log.e(TAG, "canDrawOverlays=$canDraw")

        if (canDraw) {
            // Show overlay directly — this activity has a valid window context
            // Keep activity alive briefly so WindowManager can attach the view
            Handler(Looper.getMainLooper()).post {
                Log.e(TAG, "Calling showNow directly")
                val shown = AssistantOverlayController.showNow(
                    this,
                    status = getCurrentWaifuName(),
                    transcript = "How can I help?",
                    autoHideMs = 300_000L
                )
                Log.e(TAG, "showNow returned: $shown")

                // Also start the service so it can handle voice commands
                try {
                    val svcIntent = Intent(this, AssistantForegroundService::class.java)
                    if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                        startForegroundService(svcIntent)
                    } else {
                        startService(svcIntent)
                    }
                } catch (e: Exception) {
                    Log.e(TAG, "startService failed: ${e.message}")
                }

                // Delay finish so overlay attaches before activity dies
                Handler(Looper.getMainLooper()).postDelayed({
                    finish()
                    @Suppress("DEPRECATION")
                    overridePendingTransition(0, 0)
                }, 200)
            }
        } else if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
            val intent = Intent(
                Settings.ACTION_MANAGE_OVERLAY_PERMISSION,
                Uri.parse("package:$packageName")
            ).apply { addFlags(Intent.FLAG_ACTIVITY_NEW_TASK) }
            startActivity(intent)
            finish()
            @Suppress("DEPRECATION")
            overridePendingTransition(0, 0)
        } else {
            finish()
        }
    }
}
