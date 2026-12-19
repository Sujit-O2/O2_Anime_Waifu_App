package com.example.anime_waifu

import android.Manifest
import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.app.Service
import android.content.Context
import android.content.Intent
import android.content.pm.ServiceInfo
import android.database.ContentObserver
import android.database.Cursor
import android.os.Build
import android.os.Handler
import android.os.IBinder
import android.os.Looper
import android.provider.CallLog
import android.provider.ContactsContract
import android.telephony.SmsManager
import android.telephony.SubscriptionManager
import android.telephony.TelephonyCallback
import android.telephony.TelephonyManager
import android.util.Log
import androidx.core.app.NotificationCompat
import androidx.core.content.ContextCompat

/**
 * Native Android Service that monitors incoming calls independently of Flutter.
 *
 * Detection strategy (robust across Android 9–15):
 *  - Registers a telephony call-state listener (PhoneStateListener pre-31,
 *    TelephonyCallback on 31+) to detect the RINGING → IDLE (unanswered)
 *    transition. On Android 9+ the incoming number is NOT delivered to this
 *    callback unless READ_CALL_LOG (and/or READ_PHONE_NUMBERS) is granted.
 *  - Reads the number from the Call Log after a short delay (the system writes
 *    the missed-call row a few hundred ms after the call ends — querying
 *    immediately can race and miss it, so we retry). Needs READ_CALL_LOG.
 *  - A ContentObserver on the Call Log acts as a backup trigger.
 *  - A NotificationListenerService (see LauncherNotificationListenerService)
 *    detects the system "Missed call" notification and can extract the number
 *    directly from its text — this works WITHOUT READ_CALL_LOG for unknown
 *    (non-contact) callers, which is the common hard-restricted Android 11+ case.
 *
 * When a missed call is confirmed:
 *  - If Flutter is alive (CallMonitorBridge.onMissedCall set), forward the
 *    number so Flutter can send an AI-generated SMS reply.
 *  - If Flutter is not alive, send a default SMS directly.
 *
 * Started from BootReceiver (reboot), MainActivity, and
 * AssistantForegroundService. Uses a foreground notification so Android 12+
 * keeps it alive.
 */
class CallMonitorService : Service() {

    companion object {
        private const val TAG = "CallMonitorService"
        private const val CHANNEL_ID = "call_monitor_channel_v1"
        private const val NOTIFICATION_ID = 3003
        private const val DEFAULT_MESSAGE =
            "Sorry, I missed your call. I'm busy right now — I'll call you back later. Thanks!"
        private const val PREFS_NAME = "assistant_prefs"
        private const val PREFS_ENABLED_KEY = "call_monitor_enabled"

        /** Max age (ms) of a call-log row we still treat as "this missed call". */
        private const val LOG_LOOKUP_WINDOW_MS = 20_000L
        private const val cooldownMs = 30_000L

        @Volatile
        private var lastHandledMs = 0L

        fun isEnabled(context: Context): Boolean {
            return try {
                context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
                    .getBoolean(PREFS_ENABLED_KEY, true)
            } catch (_: Exception) { true }
        }

        fun start(context: Context) {
            val intent = Intent(context, CallMonitorService::class.java)
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                context.startForegroundService(intent)
            } else {
                context.startService(intent)
            }
        }

        /**
         * Returns an SmsManager bound to Android's selected SMS SIM. If the
         * user has not selected a default and there is exactly one active SIM,
         * use that SIM. For dual-SIM devices without a default, fail clearly
         * instead of silently trying an invalid subscription.
         */
        @JvmStatic
        fun smsManagerForSelectedSim(context: Context): SmsManager? {
            return try {
                val defaultSubId = SubscriptionManager.getDefaultSmsSubscriptionId()
                if (defaultSubId != SubscriptionManager.INVALID_SUBSCRIPTION_ID) {
                    @Suppress("DEPRECATION")
                    return SmsManager.getSmsManagerForSubscriptionId(defaultSubId)
                }

                val subscriptions = context
                    .getSystemService(SubscriptionManager::class.java)
                    ?.activeSubscriptionInfoList
                    .orEmpty()
                if (subscriptions.size == 1) {
                    @Suppress("DEPRECATION")
                    SmsManager.getSmsManagerForSubscriptionId(
                        subscriptions.single().subscriptionId
                    )
                } else {
                    null
                }
            } catch (e: Exception) {
                Log.w(TAG, "Could not resolve the selected SMS SIM: ${e.message}")
                null
            }
        }

        /** Shared processing path used by the service AND the notification listener. */
        @JvmStatic
        fun processMissedCall(context: Context, number: String, durationMs: Long) {
            if (number.isBlank()) {
                Log.w(TAG, "Empty number — skipping")
                return
            }
            if (!isEnabled(context)) {
                Log.d(TAG, "Call Monitor disabled — skipping")
                return
            }

            val now = System.currentTimeMillis()
            if (now - lastHandledMs < cooldownMs) {
                Log.d(TAG, "Cooldown active — skipping (${now - lastHandledMs}ms since last)")
                return
            }
            lastHandledMs = now

            val flutterHandler = CallMonitorBridge.onMissedCall
            if (flutterHandler != null) {
                Log.d(TAG, "Flutter is available — forwarding missed call event")
                val delivered = flutterHandler.invoke(number, durationMs)
                if (delivered) return
                Log.d(TAG, "Event not delivered to Flutter (engine gone) — falling back to SMS")
            }
            sendDefaultSms(context, number)
        }

        private fun sendDefaultSms(context: Context, number: String) {
            if (ContextCompat.checkSelfPermission(context, Manifest.permission.SEND_SMS)
                != android.content.pm.PackageManager.PERMISSION_GRANTED) {
                Log.w(TAG, "SEND_SMS not granted — can't auto-send fallback")
                return
            }
            try {
                val sms = smsManagerForSelectedSim(context)
                if (sms == null) {
                    Log.w(TAG, "No default SMS SIM selected — can't send fallback SMS")
                    return
                }
                val parts = sms.divideMessage(DEFAULT_MESSAGE)
                if (parts.size > 1) {
                    sms.sendMultipartTextMessage(number, null, parts, null, null)
                } else {
                    sms.sendTextMessage(number, null, parts.first(), null, null)
                }
                Log.i(TAG, "Fallback SMS submitted to $number using the selected SIM")
            } catch (e: SecurityException) {
                Log.w(TAG, "SEND_SMS not granted — can't auto-send")
            } catch (e: Exception) {
                Log.e(TAG, "Failed to send SMS: ${e.message}", e)
            }
        }

        /** Reads the most recent MISSED call from the Call Log within the window.
         *  Requires READ_CALL_LOG; returns null otherwise. */
        @JvmStatic
        fun queryLatestMissedCallNumber(context: Context): String? {
            if (ContextCompat.checkSelfPermission(context, Manifest.permission.READ_CALL_LOG)
                != android.content.pm.PackageManager.PERMISSION_GRANTED) return null
            val now = System.currentTimeMillis()
            if (now - lastHandledMs < cooldownMs) return null
            try {
                val cursor = context.contentResolver.query(
                    CallLog.Calls.CONTENT_URI,
                    arrayOf(CallLog.Calls.NUMBER, CallLog.Calls.DATE),
                    "${CallLog.Calls.TYPE} = ? AND ${CallLog.Calls.DATE} > ?",
                    arrayOf(
                        CallLog.Calls.MISSED_TYPE.toString(),
                        (now - LOG_LOOKUP_WINDOW_MS).toString()
                    ),
                    "${CallLog.Calls.DATE} DESC"
                )
                cursor?.use {
                    if (it.moveToFirst()) {
                        val number = it.getString(0) ?: ""
                        val date = it.getLong(1)
                        if (number.isNotBlank() && now - date < LOG_LOOKUP_WINDOW_MS) {
                            return number
                        }
                    }
                }
            } catch (e: Exception) {
                Log.w(TAG, "Call log query failed: ${e.message}")
            }
            return null
        }

        /** Extracts a phone number from free text (e.g. a notification title).
         *  Useful for unknown callers whose number appears in the missed-call
         *  notification without needing READ_CALL_LOG. */
        @JvmStatic
        fun extractNumberFromText(text: String): String? {
            if (text.isBlank()) return null
            val regex = Regex("(\\+\\d{1,3}[\\s.-]?)?(\\(?\\d{2,4}\\)?[\\s.-]?){2,}\\d{2,}")
            val match = regex.find(text) ?: return null
            var raw = match.value.replace(Regex("[^\\d+]"), "")
            if (raw.startsWith("00")) raw = "+" + raw.substring(2)
            return if (raw.length >= 7) raw else null
        }

        /**
         * Shared missed-call handling for every NotificationListenerService in
         * the app. Android lets the user enable listener components
         * individually, so whichever component the user toggles must be able
         * to drive the auto-reply; relying on only one component left call
         * monitoring dead when the other component was enabled.
         */
        @JvmStatic
        fun handleMissedCallNotification(context: Context, pkg: String, combined: String) {
            if (!isEnabled(context)) return
            val isMissed = isDialerPackage(pkg) ||
                combined.contains("missed call", ignoreCase = true) ||
                (combined.contains("missed", ignoreCase = true) &&
                    combined.contains("call", ignoreCase = true))
            if (!isMissed) return

            val number = extractNumberFromText(combined)
                ?: queryLatestMissedCallNumber(context)
                ?: resolveNumberByContactName(context, combined)
            if (number != null) {
                Log.i(TAG, "Missed-call notification -> processing $number")
                processMissedCall(context, number, 0)
            }
        }

        private fun isDialerPackage(pkg: String): Boolean {
            val lower = pkg.lowercase()
            return lower.contains("dialer") || lower.contains("com.android.phone") ||
                lower.contains("telecom") || lower.contains("incallui") ||
                lower.contains("server.telecom") || lower.contains("google.android.dialer") ||
                (lower.contains("samsung") && lower.contains("call")) ||
                lower.contains("call") || lower.contains("contacts")
        }

        private fun resolveNumberByContactName(context: Context, combined: String): String? {
            if (ContextCompat.checkSelfPermission(context, Manifest.permission.READ_CONTACTS)
                != android.content.pm.PackageManager.PERMISSION_GRANTED) {
                return null
            }
            val candidates = linkedSetOf<String>()
            Regex("(?i)missed\\s+call(?:\\s+from)?\\s*[:\\-]?\\s*(.+)$")
                .find(combined)?.groupValues?.getOrNull(1)?.let { candidates += it }
            combined.replace(Regex("(?i)missed\\s+call(\\s+from)?"), " ")
                .trim().takeIf { it.isNotBlank() }?.let { candidates += it }

            for (candidate in candidates) {
                val name = candidate.trim().trim('.', ':', '-')
                    .takeIf { it.length in 2..60 && it.none(Char::isDigit) } ?: continue
                queryContactNumber(
                    context,
                    ContactsContract.CommonDataKinds.Phone.DISPLAY_NAME + " = ?",
                    arrayOf(name),
                )?.let { return it }
                queryContactNumber(
                    context,
                    ContactsContract.CommonDataKinds.Phone.DISPLAY_NAME + " LIKE ?",
                    arrayOf("%$name%"),
                )?.let { return it }
            }
            return null
        }

        private fun queryContactNumber(
            context: Context,
            selection: String,
            args: Array<String>,
        ): String? {
            return try {
                context.contentResolver.query(
                    ContactsContract.CommonDataKinds.Phone.CONTENT_URI,
                    arrayOf(ContactsContract.CommonDataKinds.Phone.NUMBER),
                    selection,
                    args,
                    null,
                )?.use { cursor ->
                    if (cursor.moveToFirst()) {
                        val raw = cursor.getString(0)?.replace(Regex("[^\\d+]"), "") ?: ""
                        if (raw.length >= 7) raw else null
                    } else {
                        null
                    }
                }
            } catch (e: Exception) {
                Log.w(TAG, "Contact lookup failed: ${e.message}")
                null
            }
        }
    }

    @Volatile private var wasRinging = false
    @Volatile private var wasAnswered = false
    @Volatile private var missedNumber = ""
    @Volatile private var missedTime = 0L

    private val telephonyManager: TelephonyManager? by lazy {
        getSystemService(Context.TELEPHONY_SERVICE) as? TelephonyManager
    }

    private var callListener: Any? = null
    private var useTelephonyCallback = false

    private val mainHandler = Handler(Looper.getMainLooper())
    private var callLogObserver: ContentObserver? = null

    private fun hasPerm(perm: String): Boolean =
        ContextCompat.checkSelfPermission(this, perm) == android.content.pm.PackageManager.PERMISSION_GRANTED

    override fun onCreate() {
        super.onCreate()
        Log.d(TAG, "Starting call monitoring")
        createNotificationChannel()
        registerCallStateListener()
        registerCallLogObserver()
    }

    /** Registers the telephony call-state listener. Safe to call repeatedly. */
    private fun registerCallStateListener() {
        if (callListener != null) return
        try {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
                val callback = object : TelephonyCallback(), TelephonyCallback.CallStateListener {
                    override fun onCallStateChanged(state: Int) {
                        handleCallStateChange(state, null)
                    }
                }
                telephonyManager?.registerTelephonyCallback(mainExecutor, callback)
                callListener = callback
                useTelephonyCallback = true
            } else {
                @Suppress("DEPRECATION")
                val listener = object : android.telephony.PhoneStateListener() {
                    @Suppress("DEPRECATION")
                    override fun onCallStateChanged(state: Int, phoneNumber: String?) {
                        handleCallStateChange(state, phoneNumber)
                    }
                }
                @Suppress("DEPRECATION")
                telephonyManager?.listen(listener, android.telephony.PhoneStateListener.LISTEN_CALL_STATE)
                callListener = listener
            }
            Log.d(TAG, "Telephony listener registered")
        } catch (e: SecurityException) {
            Log.w(TAG, "READ_PHONE_STATE not granted — can't listen for calls")
        } catch (e: Exception) {
            Log.w(TAG, "Failed to register telephony listener: ${e.message}")
        }
    }

    /** ContentObserver on the Call Log so missed calls are caught even if the
     *  telephony callback number is blank (Android 12+). */
    private fun registerCallLogObserver() {
        if (callLogObserver != null) return
        if (!hasPerm(Manifest.permission.READ_CALL_LOG)) {
            Log.d(TAG, "READ_CALL_LOG not granted — skipping call-log observer")
            return
        }
        try {
            callLogObserver = object : ContentObserver(mainHandler) {
                override fun onChange(selfChange: Boolean) {
                    scheduleMissedCallCheck()
                }
            }
            contentResolver.registerContentObserver(
                CallLog.Calls.CONTENT_URI, true, callLogObserver!!
            )
            Log.d(TAG, "Call log observer registered")
        } catch (e: Exception) {
            Log.w(TAG, "Failed to register call log observer: ${e.message}")
        }
    }

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        val notification = buildNotification()
        try {
            if (Build.VERSION.SDK_INT >= 34) {
                startForeground(
                    NOTIFICATION_ID,
                    notification,
                    ServiceInfo.FOREGROUND_SERVICE_TYPE_DATA_SYNC
                )
            } else if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
                startForeground(NOTIFICATION_ID, notification,
                    ServiceInfo.FOREGROUND_SERVICE_TYPE_DATA_SYNC)
            } else {
                @Suppress("DEPRECATION")
                startForeground(NOTIFICATION_ID, notification)
            }
        } catch (e: Exception) {
            Log.w(TAG, "startForeground failed: ${e.message}")
        }
        registerCallStateListener()
        registerCallLogObserver()
        return START_STICKY
    }

    override fun onDestroy() {
        Log.d(TAG, "Stopping call monitoring")
        try {
            if (useTelephonyCallback) {
                telephonyManager?.unregisterTelephonyCallback(callListener as TelephonyCallback)
            } else {
                @Suppress("DEPRECATION")
                telephonyManager?.listen(callListener as? android.telephony.PhoneStateListener, android.telephony.PhoneStateListener.LISTEN_NONE)
            }
        } catch (_: Exception) {}
        try {
            callLogObserver?.let { contentResolver.unregisterContentObserver(it) }
        } catch (_: Exception) {}
        callListener = null
        callLogObserver = null
        super.onDestroy()
    }

    override fun onBind(intent: Intent?): IBinder? = null

    private fun handleCallStateChange(state: Int, phoneNumber: String?) {
        when (state) {
            TelephonyManager.CALL_STATE_RINGING -> {
                missedNumber = phoneNumber ?: ""
                missedTime = System.currentTimeMillis()
                wasRinging = true
                wasAnswered = false
                Log.i(TAG, "Incoming call ringing (number present=${phoneNumber?.isNotBlank() == true})")
            }
            TelephonyManager.CALL_STATE_OFFHOOK -> {
                if (wasRinging) wasAnswered = true
                wasRinging = false
            }
            TelephonyManager.CALL_STATE_IDLE -> {
                if (wasRinging && !wasAnswered) {
                    val duration = System.currentTimeMillis() - missedTime
                    val direct = if (missedNumber.isNotBlank()) missedNumber else (phoneNumber ?: "")
                    Log.i(TAG, "Missed call detected (direct number present=${direct.isNotBlank()}, rang ${duration}ms)")
                    onMissedCallDetected(direct)
                }
                wasRinging = false
                wasAnswered = false
            }
        }
    }

    private fun onMissedCallDetected(directNumber: String) {
        if (!isEnabled(this)) {
            Log.d(TAG, "Call Monitor disabled — skipping")
            return
        }
        if (directNumber.isNotBlank()) {
            processMissedCall(this, directNumber, 0)
        }
        scheduleMissedCallCheck()
    }

    private fun scheduleMissedCallCheck() {
        if (!hasPerm(Manifest.permission.READ_CALL_LOG)) {
            Log.d(TAG, "READ_CALL_LOG not granted — cannot resolve number from log")
            return
        }
        mainHandler.postDelayed({ queryAndProcessMissedCall() }, 1500)
        mainHandler.postDelayed({ queryAndProcessMissedCall() }, 4000)
    }

    private fun queryAndProcessMissedCall() {
        if (!isEnabled(this)) return
        val number = CallMonitorService.queryLatestMissedCallNumber(this) ?: return
        processMissedCall(this, number, 0)
    }

    // The instance-level handleMissedCall is kept for API compatibility; it
    // delegates to the shared companion path.
    private fun handleMissedCall(number: String, durationMs: Long) {
        processMissedCall(this, number, durationMs)
    }

    private fun createNotificationChannel() {
        val channel = NotificationChannel(
            CHANNEL_ID,
            "Call Monitor",
            NotificationManager.IMPORTANCE_MIN
        ).apply {
            setShowBadge(false)
            setSound(null, null)
            enableVibration(false)
        }
        val nm = getSystemService(NotificationManager::class.java)
        nm?.createNotificationChannel(channel)
    }

    private fun buildNotification(): Notification {
        val pendingIntent = buildLaunchPendingIntent()
        return NotificationCompat.Builder(this, CHANNEL_ID)
            .setContentTitle("Call Monitor")
            .setContentText("Monitoring missed calls")
            .setSmallIcon(android.R.drawable.ic_menu_call)
            .setOngoing(true)
            .setContentIntent(pendingIntent)
            .setPriority(NotificationCompat.PRIORITY_MIN)
            .setSilent(true)
            .setCategory(NotificationCompat.CATEGORY_SERVICE)
            .build()
    }

    private fun buildLaunchPendingIntent(): PendingIntent {
        val intent = packageManager.getLaunchIntentForPackage(packageName)
        val ctx = this
        return if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
            PendingIntent.getActivity(ctx, 3004, intent, PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT)
        } else {
            PendingIntent.getActivity(ctx, 3004, intent, PendingIntent.FLAG_UPDATE_CURRENT)
        }
    }
}
