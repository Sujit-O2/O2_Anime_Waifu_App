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
import android.telephony.SmsManager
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
 *    callback unless READ_CALL_LOG (and/or READ_PHONE_NUMBERS) is granted, so
 *    the number is blank here on most modern devices.
 *  - Because the number is unreliable from the callback, we ALSO read the
 *    Call Log after a short delay (the system writes the missed-call row a few
 *    hundred ms after the call ends — querying immediately can race and miss
 *    it, so we retry). The Call Log query requires READ_CALL_LOG.
 *  - A ContentObserver on the Call Log acts as a backup trigger.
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

        fun start(context: Context) {
            val intent = Intent(context, CallMonitorService::class.java)
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                context.startForegroundService(intent)
            } else {
                context.startService(intent)
            }
        }

        /** Returns whether the user has the Call Monitor feature enabled. */
        fun isEnabled(context: Context): Boolean {
            return try {
                context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
                    .getBoolean(PREFS_ENABLED_KEY, true)
            } catch (_: Exception) { true }
        }
    }

    @Volatile private var wasRinging = false
    @Volatile private var wasAnswered = false
    @Volatile private var missedNumber = ""
    @Volatile private var missedTime = 0L
    @Volatile private var lastHandledMs = 0L
    private val cooldownMs = 30_000L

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

    /**
     * Registers the telephony call-state listener. Safe to call repeatedly —
     * only (re)registers if not already listening. Used both on first start and
     * when the service is (re)started after the user grants permissions.
     */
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

    /** Registers a ContentObserver on the Call Log so missed calls are caught
     *  even if the telephony callback number is blank (Android 12+). */
    private fun registerCallLogObserver() {
        if (callLogObserver != null) return
        if (!hasPerm(Manifest.permission.READ_CALL_LOG)) {
            Log.d(TAG, "READ_CALL_LOG not granted — skipping call-log observer")
            return
        }
        try {
            callLogObserver = object : ContentObserver(mainHandler) {
                override fun onChange(selfChange: Boolean) {
                    // The new missed-call row may not be committed yet; let the
                    // delayed log query handle timing. Just trigger a check.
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
        // If the listeners weren't registered earlier (e.g. permissions missing
        // at boot), try again now that the service is (re)started.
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
                Log.d(TAG, "Incoming call ringing (number present=${phoneNumber?.isNotBlank() == true})")
            }
            TelephonyManager.CALL_STATE_OFFHOOK -> {
                if (wasRinging) wasAnswered = true
                wasRinging = false
            }
            TelephonyManager.CALL_STATE_IDLE -> {
                if (wasRinging && !wasAnswered) {
                    val duration = System.currentTimeMillis() - missedTime
                    val direct = if (missedNumber.isNotBlank()) missedNumber else (phoneNumber ?: "")
                    Log.d(TAG, "Missed call detected (direct number present=${direct.isNotBlank()}, rang ${duration}ms)")
                    onMissedCallDetected(direct)
                }
                wasRinging = false
                wasAnswered = false
            }
        }
    }

    /**
     * Called when a missed call is suspected. If the number is already known
     * from the callback we process it immediately; either way we also schedule
     * a Call Log lookup (the most reliable source of the number on modern
     * Android) a moment later.
     */
    private fun onMissedCallDetected(directNumber: String) {
        if (!isEnabled(this)) {
            Log.d(TAG, "Call Monitor disabled — skipping")
            return
        }
        if (directNumber.isNotBlank()) {
            handleMissedCall(directNumber, 0)
        }
        scheduleMissedCallCheck()
    }

    /** Schedules delayed Call Log lookups (with retry) to fetch the number. */
    private fun scheduleMissedCallCheck() {
        if (!hasPerm(Manifest.permission.READ_CALL_LOG)) {
            Log.d(TAG, "READ_CALL_LOG not granted — cannot resolve number from log")
            return
        }
        // Two passes: immediate-ish and a later retry to beat the log-write race.
        mainHandler.postDelayed({ queryAndProcessMissedCall() }, 1500)
        mainHandler.postDelayed({ queryAndProcessMissedCall() }, 4000)
    }

    private fun queryAndProcessMissedCall() {
        if (!isEnabled(this)) return
        val number = queryLatestMissedCallNumber() ?: return
        handleMissedCall(number, 0)
    }

    /** Reads the most recent MISSED call from the Call Log within the window. */
    private fun queryLatestMissedCallNumber(): String? {
        val now = System.currentTimeMillis()
        if (now - lastHandledMs < cooldownMs) return null
        try {
            val cursor = contentResolver.query(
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

    private fun handleMissedCall(number: String, durationMs: Long) {
        if (number.isBlank()) {
            Log.w(TAG, "Empty number — skipping")
            return
        }

        // Debounce: ignore if we just handled a missed call
        val now = System.currentTimeMillis()
        if (now - lastHandledMs < cooldownMs) {
            Log.d(TAG, "Cooldown active — skipping (${now - lastHandledMs}ms since last)")
            return
        }
        lastHandledMs = now

        // Check user preference (persisted from Dart)
        if (!isEnabled(this)) {
            Log.d(TAG, "Call Monitor disabled by user — skipping")
            return
        }

        // Try Flutter first — if it's alive it will send an AI-generated SMS
        val flutterHandler = CallMonitorBridge.onMissedCall
        if (flutterHandler != null) {
            Log.d(TAG, "Flutter is available — forwarding missed call event")
            val delivered = flutterHandler.invoke(number, durationMs)
            if (delivered) {
                return
            }
            Log.d(TAG, "Event not delivered to Flutter (engine gone) — falling back to SMS")
        }

        // Flutter not available — send default SMS directly
        sendDefaultSms(number)
    }

    private fun sendDefaultSms(number: String) {
        try {
            val sms = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
                getSystemService(SmsManager::class.java)
            } else {
                @Suppress("DEPRECATION")
                SmsManager.getDefault()
            }
            sms.sendTextMessage(number, null, DEFAULT_MESSAGE, null, null)
            Log.d(TAG, "Default SMS sent to $number")
        } catch (e: SecurityException) {
            Log.w(TAG, "SEND_SMS not granted — can't auto-send")
        } catch (e: Exception) {
            Log.e(TAG, "Failed to send SMS: ${e.message}")
        }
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
