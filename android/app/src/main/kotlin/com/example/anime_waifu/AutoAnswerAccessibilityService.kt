package com.example.anime_waifu

import android.accessibilityservice.AccessibilityService
import android.accessibilityservice.AccessibilityServiceInfo
import android.content.Context
import android.content.SharedPreferences
import android.content.pm.PackageManager
import android.Manifest
import android.media.AudioManager
import android.net.Uri
import android.os.Build
import android.os.Handler
import android.os.Looper
import android.provider.ContactsContract
import android.telecom.TelecomManager
import android.telephony.PhoneStateListener
import android.telephony.TelephonyManager
import android.util.Log
import android.view.accessibility.AccessibilityEvent
import android.view.accessibility.AccessibilityNodeInfo
import androidx.core.content.ContextCompat

/**
 * Auto-answers incoming calls by simulating a tap on the system dialer's
 * "Answer" button. This is required because on Android 10+ a third-party app
 * cannot call TelecomManager.acceptRingingCall() unless it is the default dialer.
 *
 * Enabling the feature has two layers:
 *   1. The app-level toggle (stored in shared prefs as AUTO_ANSWER_ENABLED).
 *   2. The user actually enabling this Accessibility Service in system settings.
 * The service only acts when BOTH are true.
 *
 * Optional: when CONTACTS_ONLY is on, only calls from saved contacts are
 * answered. The ringing number is captured via a PhoneStateListener (needs
 * READ_PHONE_NUMBERS) and matched against the device contacts (READ_CONTACTS).
 */
class AutoAnswerAccessibilityService : AccessibilityService() {

    private lateinit var prefs: SharedPreferences
    private val handler = Handler(Looper.getMainLooper())
    private var scheduledAnswer: Runnable? = null
    private var answeredThisCall = false
    private var ringingNumber: String? = null
    private var wasRinging = false
    private var telephonyManager: TelephonyManager? = null
    private var audioManager: AudioManager? = null
    private var paymentShieldActive = false
    private var overlayWasVisibleBeforePayment = false

    private val phoneStateListener = object : PhoneStateListener() {
        override fun onCallStateChanged(state: Int, phoneNumber: String?) {
            when (state) {
                TelephonyManager.CALL_STATE_RINGING -> {
                    ringingNumber = phoneNumber
                    wasRinging = true
                }
                TelephonyManager.CALL_STATE_OFFHOOK -> {
                    // Call became active. If it was an incoming ring, signal the
                    // AI Receptionist (speakerphone on so the app can hear/speak).
                    if (wasRinging) {
                        wasRinging = false
                        enableSpeakerphone(true)
                        Bridge.sendAutoAnswerEvent("answered")
                    }
                }
                TelephonyManager.CALL_STATE_IDLE -> {
                    ringingNumber = null
                    wasRinging = false
                    answeredThisCall = false
                    cancelScheduled()
                    enableSpeakerphone(false)
                    Bridge.sendAutoAnswerEvent("ended")
                }
            }
        }
    }

    companion object {
        private const val TAG = "AutoAnswerService"
        const val PREFS_NAME = "assistant_prefs"
        const val KEY_ENABLED = "auto_answer_enabled"
        const val KEY_DELAY_MS = "auto_answer_delay_ms"
        const val KEY_CONTACTS_ONLY = "auto_answer_contacts_only"
        const val KEY_ANSWERED = "auto_answer_answered_count"

        // Common Indian UPI apps. Keep their windows out of the auto-answer
        // scanner and hide any floating assistant while a payment is in use.
        private val PAYMENT_APP_PACKAGES = setOf(
            "com.google.android.apps.nbu.paisa.user", // Google Pay
            "com.phonepe.app",
            "net.one97.paytm",
            "in.org.npci.upiapp", // BHIM
            "in.amazon.mShop.android.shopping", // Amazon Pay
            "com.mobikwik_new",
            "com.freecharge.android",
            "com.axis.mobile", // Axis Mobile / UPI
            "com.sbi.lotusintouch", // YONO SBI
            "com.icicibank.pockets", // iMobile / Pockets
        )

        // Broad keyword list: covers en + OEM labels in multiple languages,
        // swipe hints and verb variants. All compared lowercased.
        val ANSWER_KEYWORDS = listOf(
            "answer", "accept", "pick up", "pickup", "receive", "attend",
            "swipe", "slide", "drag", "anu", "jawab", "उठा", "ਉਠा",
            "받", "응답", "수락", "atender", "contestar", "aceptar",
            "répondre", "accepter", "antworten", "annehmen", "rispondi"
        )
        val DECLINE_KEYWORDS = listOf(
            "decline", "reject", "dismiss", "ignore", "hang up", "hangup",
            "end", "cancel", "거", "거절", "拒", "rechazar", "ignorer", "ablehnen"
        )

        fun isEnabled(context: Context): Boolean =
            context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
                .getBoolean(KEY_ENABLED, false)

        fun getDelayMs(context: Context): Long =
            context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
                .getLong(KEY_DELAY_MS, 1500L)

        fun isContactsOnly(context: Context): Boolean =
            context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
                .getBoolean(KEY_CONTACTS_ONLY, false)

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
        // Capture the ringing number for the contacts-only filter.
        if (ContextCompat.checkSelfPermission(this, Manifest.permission.READ_PHONE_STATE)
            == PackageManager.PERMISSION_GRANTED
        ) {
            try {
                telephonyManager =
                    getSystemService(Context.TELEPHONY_SERVICE) as TelephonyManager
                telephonyManager?.listen(phoneStateListener, PhoneStateListener.LISTEN_CALL_STATE)
            } catch (_: Exception) {
                telephonyManager = null
            }
        }
        try {
            audioManager = getSystemService(Context.AUDIO_SERVICE) as AudioManager
        } catch (_: Exception) {
            audioManager = null
        }
    }

    override fun onAccessibilityEvent(event: AccessibilityEvent?) {
        val packageName = event?.packageName?.toString()
        val isPaymentApp = packageName in PAYMENT_APP_PACKAGES

        // Hide only for the payment session. The overlay permission and
        // assistant remain enabled; restore the overlay when leaving the UPI app.
        if (isPaymentApp) {
            if (!paymentShieldActive) {
                overlayWasVisibleBeforePayment = AssistantOverlayController.isShowing()
                paymentShieldActive = true
            }
            AssistantOverlayController.hide()
            cancelScheduled()
            return
        } else if (paymentShieldActive) {
            paymentShieldActive = false
            if (overlayWasVisibleBeforePayment) {
                AssistantOverlayController.show(
                    this,
                    status = NativeWaifuProfiles.current(this).name,
                    transcript = "How can I help?",
                )
            }
            overlayWasVisibleBeforePayment = false
        }

        if (!prefs.getBoolean(KEY_ENABLED, false)) {
            cancelScheduled()
            return
        }
        val root = rootInActiveWindow ?: return
        try {
            if (isIncomingCallScreen(root)) {
                if (!answeredThisCall) maybeScheduleAnswer()
            } else {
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
        var hasAnswer = false
        var hasDecline = false
        var swipeHint = false
        fun walk(node: AccessibilityNodeInfo) {
            val label = (node.text ?: node.contentDescription)?.toString().orEmpty()
            val l = label.lowercase()
            val clickable = node.isClickable
            // Check every node for answer hints, not only clickable ones — many
            // OEM dialers have swipe containers that aren't marked clickable.
            if (ANSWER_KEYWORDS.any { l.contains(it) } || matchesAnswerId(node)) {
                hasAnswer = true
                if (l.contains("swipe") || l.contains("slide") || l.contains("drag")) swipeHint = true
            }
            if (DECLINE_KEYWORDS.any { l.contains(it) } || matchesDeclineId(node)) hasDecline = true
            // If node itself looks like answer control but isn't marked clickable,
            // still consider its child clickable containers.
            for (i in 0 until node.childCount) {
                node.getChild(i)?.let { walk(it) }
            }
        }
        walk(root)
        // More permissive: swipe-to-answer UIs often show only one handle,
        // so answer alone with a swipe hint is enough. Otherwise require answer.
        if (hasAnswer && swipeHint) return true
        // Strict dual-button screen, but fall back to answer-only if decline not found
        // (many modern UIs hide decline behind swipe).
        return hasAnswer
    }

    private fun maybeScheduleAnswer() {
        if (scheduledAnswer != null) return // already scheduled for this call

        // Contacts-only filter: skip if the caller isn't a saved contact.
        if (prefs.getBoolean(KEY_CONTACTS_ONLY, false) && !isContact(ringingNumber)) {
            Log.i(TAG, "Contacts-only: skipping non-contact call ($ringingNumber)")
            return
        }

        // Try TelecomManager first — on Android 8/9 and on rooted/oem devices it
        // can answer even for non-default dialer. If it succeeds, no need for UI tap.
        if (tryAcceptViaTelecom()) {
            answeredThisCall = true
            incrementAnswered()
            Log.i(TAG, "Auto-answered via TelecomManager")
            return
        }

        val delay = getDelayMs(this)
        scheduledAnswer = Runnable {
            scheduledAnswer = null
            if (answeredThisCall) return@Runnable
            // Retry telecom at fire time too — UI may not be ready yet.
            if (tryAcceptViaTelecom()) {
                answeredThisCall = true
                incrementAnswered()
                Log.i(TAG, "Auto-answered via TelecomManager (delayed)")
                return@Runnable
            }
            val r = rootInActiveWindow
            r?.let {
                try {
                    if (clickAnswer(it) || performSwipeAnswer(it)) {
                         answeredThisCall = true
                         incrementAnswered()
                         Log.i(TAG, "Auto-answered incoming call via accessibility")
                     } else {
                         Log.w(TAG, "clickAnswer failed — no answer node found")
                     }
                } finally {
                    it.recycle()
                }
            }
        }
        handler.postDelayed(scheduledAnswer!!, delay)
    }

    /** Tries TelecomManager.acceptRingingCall() — works with ANSWER_PHONE_CALLS on
     *  many devices/Android versions without being default dialer. Returns true on
     *  success. */
    private fun tryAcceptViaTelecom(): Boolean {
        if (ContextCompat.checkSelfPermission(this, Manifest.permission.ANSWER_PHONE_CALLS)
            != PackageManager.PERMISSION_GRANTED) return false
        return try {
            val tm = getSystemService(Context.TELECOM_SERVICE) as? android.telecom.TelecomManager
                ?: return false
            tm.acceptRingingCall()
            // Give telephony stack a moment; verify via wasRinging flag later
            Thread.sleep(200)
            true
        } catch (e: SecurityException) {
            Log.w(TAG, "Telecom accept blocked (need default dialer): ${e.message}")
            false
        } catch (e: Exception) {
            Log.w(TAG, "Telecom accept failed: ${e.message}")
            false
        }
    }

    /** Fallback swipe: some UIs need a swipe, not a click. Tries a generic swipe
     *  on the answer handle. */
    private fun performSwipeAnswer(root: AccessibilityNodeInfo): Boolean {
        // Try swipe via accessibility global action or node swipe if identified
        // For now, attempt to find swipe hint node and perform ACTION_SWIPE-like click
        // on its parent (often the swipe target is clickable even when container isn't).
        fun walk(node: AccessibilityNodeInfo): Boolean {
            val label = (node.text ?: node.contentDescription)?.toString().orEmpty().lowercase()
            if (label.contains("swipe") || label.contains("slide")) {
                // Try clicking the node and its parent
                if (node.isClickable && node.performAction(AccessibilityNodeInfo.ACTION_CLICK)) return true
                node.parent?.let { p ->
                    if (p.isClickable && p.performAction(AccessibilityNodeInfo.ACTION_CLICK)) return true
                }
            }
            for (i in 0 until node.childCount) {
                node.getChild(i)?.let { if (walk(it)) return true }
            }
            return false
        }
        return walk(root)
    }

    private fun clickAnswer(root: AccessibilityNodeInfo): Boolean {
        fun walk(node: AccessibilityNodeInfo): Boolean {
            if (node.isClickable) {
                val label = (node.text ?: node.contentDescription)?.toString().orEmpty()
                val l = label.lowercase()
                if (ANSWER_KEYWORDS.any { l.contains(it) } || matchesAnswerId(node)) {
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

    private fun matchesAnswerId(node: AccessibilityNodeInfo): Boolean {
        val id = node.viewIdResourceName?.lowercase() ?: return false
        return id.contains("answer") || id.contains("accept") || id.contains("incoming")
    }

    private fun matchesDeclineId(node: AccessibilityNodeInfo): Boolean {
        val id = node.viewIdResourceName?.lowercase() ?: return false
        return id.contains("decline") || id.contains("reject") ||
            id.contains("disconnect") || id.contains("hangup") || id.contains("hang_up")
    }

    private fun isContact(number: String?): Boolean {
        if (number.isNullOrBlank()) return false
        if (ContextCompat.checkSelfPermission(this, Manifest.permission.READ_CONTACTS)
            != PackageManager.PERMISSION_GRANTED
        ) return false
        return try {
            val uri = Uri.withAppendedPath(
                ContactsContract.PhoneLookup.CONTENT_FILTER_URI,
                Uri.encode(number)
            )
            contentResolver.query(uri, arrayOf(ContactsContract.PhoneLookup._ID), null, null, null)
                ?.use { it.moveToFirst() } ?: false
        } catch (_: Exception) {
            false
        }
    }

    private fun cancelScheduled() {
        scheduledAnswer?.let { handler.removeCallbacks(it) }
        scheduledAnswer = null
    }

    private fun incrementAnswered() {
        try {
            val p = getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
            val n = p.getInt(KEY_ANSWERED, 0) + 1
            p.edit().putInt(KEY_ANSWERED, n).apply()
        } catch (_: Exception) {
        }
    }

    private fun enableSpeakerphone(on: Boolean) {
        try {
            audioManager?.isSpeakerphoneOn = on
        } catch (_: Exception) {
            // Needs MODIFY_AUDIO_SETTINGS; ignore if unavailable.
        }
    }

    override fun onInterrupt() {
        cancelScheduled()
    }

    override fun onDestroy() {
        cancelScheduled()
        try {
            telephonyManager?.listen(phoneStateListener, PhoneStateListener.LISTEN_NONE)
        } catch (_: Exception) {
        }
        telephonyManager = null
        super.onDestroy()
    }
}
