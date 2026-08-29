package com.example.anime_waifu

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.content.Intent
import android.os.Build
import android.service.notification.NotificationListenerService
import android.service.notification.StatusBarNotification
import android.util.Log
import com.example.anime_waifu.CallMonitorService

/**
 * LauncherNotificationListenerService — Reads device notifications for the O2 Launcher.
 *
 * Requires the user to grant Notification Access in Settings.
 * Sends notification data to Flutter via the Bridge EventChannel.
 */
class LauncherNotificationListenerService : NotificationListenerService() {

    companion object {
        private const val TAG = "O2NotifListener"
        private const val CHANNEL_ID = "o2_launcher_notifications"
        private const val MAX_NOTIFICATIONS = 50

        // Singleton reference for accessing from Bridge
        var instance: LauncherNotificationListenerService? = null
            private set
    }

    private val recentNotifications = mutableListOf<NotificationData>()

    data class NotificationData(
        val packageName: String,
        val appName: String,
        val title: String,
        val body: String,
        val timestamp: Long
    )

    override fun onCreate() {
        super.onCreate()
        instance = this
        createNotificationChannel()
        Log.i(TAG, "NotificationListenerService created")
    }

    override fun onDestroy() {
        super.onDestroy()
        instance = null
        Log.i(TAG, "NotificationListenerService destroyed")
    }

    override fun onNotificationPosted(sbn: StatusBarNotification?) {
        sbn ?: return

        try {
            val notification = sbn.notification ?: return
            val extras = notification.extras ?: return

            val title = extras.getCharSequence(Notification.EXTRA_TITLE)?.toString() ?: ""
            val text = extras.getCharSequence(Notification.EXTRA_TEXT)?.toString() ?: ""
            val bigText = extras.getCharSequence(Notification.EXTRA_BIG_TEXT)?.toString() ?: ""

            if (title.isEmpty() && text.isEmpty() && bigText.isEmpty()) return

            val appName = getAppName(sbn.packageName)

            val notifData = NotificationData(
                packageName = sbn.packageName,
                appName = appName,
                title = title,
                body = text,
                timestamp = sbn.postTime
            )

            synchronized(recentNotifications) {
                recentNotifications.add(0, notifData)
                if (recentNotifications.size > MAX_NOTIFICATIONS) {
                    recentNotifications.removeAt(recentNotifications.size - 1)
                }
            }

            Log.d(TAG, "Notification: $appName - $title")

            // ── Missed-call detection (Call Monitor safety net) ──────────────
            // The system/dialer posts a "Missed call" notification. We extract
            // the number from its text (works WITHOUT READ_CALL_LOG for unknown
            // callers) and fall back to the Call Log if that permission is held.
            maybeHandleMissedCall(sbn.packageName, "$title $text $bigText")
        } catch (e: Exception) {
            Log.e(TAG, "Error processing notification: ${e.message}")
        }
    }

    /**
     * If [combined] looks like a missed-call notification, try to resolve the
     * caller's number (from the text first, then the Call Log) and hand it to
     * CallMonitorService for the auto-reply.
     */
    private fun maybeHandleMissedCall(pkg: String, combined: String) {
        val isMissed = isDialerPackage(pkg) ||
            combined.contains("missed call", ignoreCase = true) ||
            combined.contains("missed", ignoreCase = true) && combined.contains("call", ignoreCase = true)
        if (!isMissed) return

        val fromText = CallMonitorService.extractNumberFromText(combined)
        val number = fromText ?: CallMonitorService.queryLatestMissedCallNumber(this)
        if (number != null) {
            Log.i(TAG, "Missed-call notification → processing $number")
            CallMonitorService.processMissedCall(this, number, 0)
        }
    }

    private fun isDialerPackage(pkg: String): Boolean {
        val lower = pkg.lowercase()
        return lower.contains("dialer") || lower.contains("com.android.phone") ||
            lower.contains("telecom") || lower.contains("incallui") ||
            lower.contains("server.telecom") || lower.contains("google.android.dialer") ||
            lower.contains("samsung") && lower.contains("call") ||
            lower.contains("call") || lower.contains("contacts")
    }

    override fun onNotificationRemoved(sbn: StatusBarNotification?) {
        // Optionally handle notification removal
    }

    /**
     * Get recent notifications as a list of maps for Flutter.
     */
    fun getRecentNotificationsMap(limit: Int = 20): List<Map<String, Any>> {
        synchronized(recentNotifications) {
            return recentNotifications.take(limit).map { notif ->
                mapOf(
                    "appName" to notif.appName,
                    "title" to notif.title,
                    "body" to notif.body,
                    "timestamp" to notif.timestamp
                )
            }
        }
    }

    /**
     * Get notifications grouped by app.
     */
    fun getGroupedNotifications(): Map<String, List<NotificationData>> {
        synchronized(recentNotifications) {
            return recentNotifications.groupBy { it.appName }
        }
    }

    /**
     * Get notification count per app.
     */
    fun getNotificationCounts(): Map<String, Int> {
        synchronized(recentNotifications) {
            return recentNotifications.groupBy { it.appName }.mapValues { it.value.size }
        }
    }

    private fun getAppName(packageName: String): String {
        return try {
            val pm = applicationContext.packageManager
            val appInfo = pm.getApplicationInfo(packageName, 0)
            pm.getApplicationLabel(appInfo).toString()
        } catch (_: Exception) {
            packageName
        }
    }

    private fun createNotificationChannel() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val channel = NotificationChannel(
                CHANNEL_ID,
                "O2 Launcher Notifications",
                NotificationManager.IMPORTANCE_LOW
            ).apply {
                description = "Used by O2 Launcher to monitor notifications"
                setShowBadge(false)
            }

            val manager = getSystemService(NotificationManager::class.java)
            manager?.createNotificationChannel(channel)
        }
    }
}
