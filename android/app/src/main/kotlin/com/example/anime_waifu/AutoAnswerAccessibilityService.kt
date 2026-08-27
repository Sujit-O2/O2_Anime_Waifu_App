package com.example.anime_waifu

import android.accessibilityservice.AccessibilityService
import android.accessibilityservice.AccessibilityServiceInfo
import android.content.Context
import android.content.SharedPreferences
import android.os.Handler
import android.os.Looper
import android.util.Log
import android.view.accessibility.AccessibilityEvent
import android.view.accessibility.AccessibilityNodeInfo

/**
 * Auto-answers incoming calls by simulating a tap on the system dialer's
 * "Answer" button. This is required because on Android 10+ a third-party app
 * cannot call TelecomManager.acceptRingingCall() unless it is the default dialer.
 *
 * Enabling the feature has two layers:
 *   1. The app-level toggle (stored in shared prefs as AUTO_ANSWER_ENABLED).
 *   2. The user actually enabling this Accessibility Service in system settings.
 * The service only acts when BOTH are true.
 */
class AutoAnswerAccessibilityService : AccessibilityService() {

    private lateinit var prefs: SharedPreferences
    private val handler = Handler(Looper.getMainLooper())
    private var scheduledAnswer: Runnable? = null
    private var answeredThisCall = false

    companion object {
        private const val TAG = "AutoAnswerService"
        const val PREFS_NAME = "assistant_prefs"
        const val KEY_ENABLED = "auto_answer_enabled"
        const val KEY_DELAY_MS = "auto_answer_delay_ms"

        // Localized-ish keywords; covers en + a few common OEM labels.
        val ANSWER_KEYWORDS = listOf("answer", "accept", "pick up", "anu", "받", "응답", "atender")
        val DECLINE_KEYWORDS = listOf("decline", "reject", "dismiss", "ignore", "거", "拒", "rechazar")

        fun isEnabled(context: Context): Boolean =
            context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
                .getBoolean(KEY_ENABLED, false)

        fun getDelayMs(context: Context): Long =
            context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
                .getLong(KEY_DELAY_MS, 1500L)

        /** True if the user has switched this service ON in system settings. */
        fun isAccessibilityEnabled(context: Context): Boolean {
            val enabled = try {
                android.provider.Settings.Secure.getString(
                    context.contentResolver,
                    "enabled_accessibility_services"
                )
            } catch (_: Exception) { null }
            if (enabled.isNullOrEmpty()) return false
            val cmp = context.packageName + "/"
            return enabled.split(":").any { it.startsWith(cmp) }
        }
    }

    override fun onServiceConnected() {
        super.onServiceConnected()
        prefs = getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
        try {
            // Preserve the XML-derived config (which sets canRetrieveWindowContent);
            // just narrow the events we listen for.
            serviceInfo = serviceInfo.apply {
                eventTypes = AccessibilityEvent.TYPE_WINDOW_STATE_CHANGED or
                    AccessibilityEvent.TYPE_WINDOW_CONTENT_CHANGED
                feedbackType = AccessibilityServiceInfo.FEEDBACK_GENERIC
                notificationTimeout = 100
            }
        } catch (e: Exception) {
            Log.e(TAG, "onServiceConnected: ${e.message}")
        }
    }

    override fun onAccessibilityEvent(event: AccessibilityEvent?) {
        if (!prefs.getBoolean(KEY_ENABLED, false)) {
            cancelScheduled()
            return
        }
        val root = rootInActiveWindow ?: return
        try {
            // Detect the start of a new call screen → reset answered flag.
            if (isIncomingCallScreen(root)) {
                if (!answeredThisCall) maybeScheduleAnswer(root)
            } else {
                // Call screen gone → allow the next call to be answered.
                answeredThisCall = false
                cancelScheduled()
            }
        } catch (e: Exception) {
            Log.e(TAG, "onAccessibilityEvent: ${e.message}")
        } finally {
            root.recycle()
        }
    }

    private fun isIncomingCallScreen(root: AccessibilityNodeInfo): Boolean {
        // Heuristic: the screen contains both an answer and a decline control.
        var hasAnswer = false
        var hasDecline = false
        fun walk(node: AccessibilityNodeInfo) {
            if (node.isClickable) {
                val label = (node.text ?: node.contentDescription)?.toString().orEmpty()
                val l = label.lowercase()
                if (ANSWER_KEYWORDS.any { l.contains(it) }) hasAnswer = true
                if (DECLINE_KEYWORDS.any { l.contains(it) }) hasDecline = true
            }
            for (i in 0 until node.childCount) {
                node.getChild(i)?.let { walk(it) }
            }
        }
        walk(root)
        return hasAnswer && hasDecline
    }

    private fun maybeScheduleAnswer(root: AccessibilityNodeInfo) {
        if (scheduledAnswer != null) return // already scheduled for this call
        val delay = getDelayMs(this)
        scheduledAnswer = Runnable {
            scheduledAnswer = null
            if (answeredThisCall) return@Runnable
            val r = rootInActiveWindow
            r?.let {
                try {
                    if (clickAnswer(it)) {
                        answeredThisCall = true
                        Log.i(TAG, "Auto-answered incoming call")
                    }
                } finally {
                    it.recycle()
                }
            }
        }
        handler.postDelayed(scheduledAnswer!!, delay)
    }

    private fun clickAnswer(root: AccessibilityNodeInfo): Boolean {
        fun walk(node: AccessibilityNodeInfo): Boolean {
            if (node.isClickable) {
                val label = (node.text ?: node.contentDescription)?.toString().orEmpty()
                val l = label.lowercase()
                if (ANSWER_KEYWORDS.any { l.contains(it) }) {
                    return node.performAction(AccessibilityNodeInfo.ACTION_CLICK)
                }
            }
            for (i in 0 until node.childCount) {
                node.getChild(i)?.let { if (walk(it)) return true }
            }
            return false
        }
        return walk(root)
    }

    private fun cancelScheduled() {
        scheduledAnswer?.let { handler.removeCallbacks(it) }
        scheduledAnswer = null
    }

    override fun onInterrupt() {
        cancelScheduled()
    }

    override fun onDestroy() {
        cancelScheduled()
        super.onDestroy()
    }
}
