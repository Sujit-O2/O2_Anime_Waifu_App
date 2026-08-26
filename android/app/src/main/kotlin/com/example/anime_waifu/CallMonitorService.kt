package com.example.anime_waifu

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.app.Service
import android.content.Context
import android.content.Intent
import android.content.pm.ServiceInfo
import android.os.Build
import android.os.IBinder
import android.telephony.SmsManager
import android.telephony.TelephonyCallback
import android.telephony.TelephonyManager
import android.util.Log
import androidx.core.app.NotificationCompat

/**
 * Native Android Service that monitors incoming calls independently of Flutter.
 *
 * - Registers a PhoneStateListener in onCreate
 * - Returns START_STICKY so the OS restarts it if killed
 * - Shows a foreground notification so Android 12+ doesn't kill it immediately
 * - When a call rings and ends without answer => missed call detected
 * - If Flutter is running (CallMonitorBridge.onMissedCall is set), forwards the
 *   event to Flutter so it can send an AI-generated SMS reply
 * - If Flutter is NOT running, sends a default SMS directly
 *
 * Started from BootReceiver (reboot), MainActivity, and AssistantForegroundService.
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

    private fun handleCallStateChange(state: Int, phoneNumber: String?) {
        when (state) {
            TelephonyManager.CALL_STATE_RINGING -> {
                missedNumber = phoneNumber ?: ""
                missedTime = System.currentTimeMillis()
                wasRinging = true
                wasAnswered = false
                Log.d(TAG, "Incoming call from: $missedNumber")
            }
            TelephonyManager.CALL_STATE_OFFHOOK -> {
                if (wasRinging) wasAnswered = true
                wasRinging = false
            }
            TelephonyManager.CALL_STATE_IDLE -> {
                if (wasRinging && !wasAnswered) {
                    var number = missedNumber
                    val duration = System.currentTimeMillis() - missedTime
                    // On Android 12+ (API 31+), TelephonyCallback doesn't provide
                    // the phone number. Fall back to querying the call log.
                    if (number.isBlank()) {
                        val logNumber = getLastMissedCallNumber()
                        if (logNumber != null) {
                            number = logNumber
                            Log.d(TAG, "Got missed call number from call log: $number")
                        }
                    }
                    Log.d(TAG, "Missed call from: $number (rang ${duration}ms)")
                    handleMissedCall(number, duration)
                }
                wasRinging = false
                wasAnswered = false
            }
        }
    }

    override fun onCreate() {
        super.onCreate()
        Log.d(TAG, "Starting call monitoring")
        createNotificationChannel()
        registerCallStateListener()
    }

    /**
     * Registers the telephony call-state listener. Safe to call multiple times —
     * only (re)registers if not already listening. Used both on first start and
     * when the service is (re)started after the user grants the required
     * permissions at runtime.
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
        // If the listener wasn't registered earlier (e.g. permissions missing at
        // boot), try again now that the service is (re)started.
        registerCallStateListener()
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
        super.onDestroy()
    }

    override fun onBind(intent: Intent?): IBinder? = null

    /**
     * Query the call log for the most recent missed call number.
     * Used as fallback on Android 12+ where TelephonyCallback doesn't provide the number.
     */
    private fun getLastMissedCallNumber(): String? {
        try {
            val cursor = contentResolver.query(
                android.provider.CallLog.Calls.CONTENT_URI,
                arrayOf(android.provider.CallLog.Calls.NUMBER),
                "${android.provider.CallLog.Calls.TYPE} = ?",
                arrayOf(android.provider.CallLog.Calls.MISSED_TYPE.toString()),
                "${android.provider.CallLog.Calls.DATE} DESC"
            )
            cursor?.use {
                if (it.moveToFirst()) {
                    return it.getString(0)
                }
            }
        } catch (_: Exception) {}
        return null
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
}
