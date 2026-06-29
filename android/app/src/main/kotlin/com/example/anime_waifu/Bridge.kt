package com.example.anime_waifu

import android.app.AlarmManager
import android.app.AppOpsManager
import android.app.NotificationManager
import android.app.PendingIntent
import android.app.usage.UsageStatsManager
import android.content.ComponentName
import android.content.ClipData
import android.content.ClipboardManager
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.net.wifi.WifiManager
import android.bluetooth.BluetoothAdapter
import android.bluetooth.BluetoothManager
import android.os.BatteryManager
import android.os.Build
import android.os.Environment
import android.os.PowerManager
import android.os.StatFs
import android.provider.AlarmClock
import android.provider.CalendarContract
import android.provider.ContactsContract
import android.telephony.SmsManager
import android.provider.Settings
import android.widget.Toast
import androidx.core.app.NotificationCompat
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.text.SimpleDateFormat
import java.util.*

/**
 * Bridge.kt — Flutter ↔ Kotlin MethodChannel communication.
 *
 * Handles all native Android device control that Flutter cannot access directly:
 * WiFi, Bluetooth, volume, brightness, flashlight, clipboard, battery,
 * alarms, calendar, contacts, notifications, media controls, etc.
 */
class Bridge(private val context: Context) : MethodChannel.MethodCallHandler, EventChannel.StreamHandler {

    companion object {
        private const val METHOD_CHANNEL = "com.o2launcher/bridge"
        private const val EVENT_CHANNEL = "com.o2launcher/bridge_events"
        var instance: Bridge? = null
            private set

        fun register(flutterEngine: FlutterEngine, context: Context) {
            val bridge = Bridge(context)
            instance = bridge

            MethodChannel(flutterEngine.dartExecutor.binaryMessenger, METHOD_CHANNEL)
                .setMethodCallHandler(bridge)

            EventChannel(flutterEngine.dartExecutor.binaryMessenger, EVENT_CHANNEL)
                .setStreamHandler(bridge)

            drainPendingEvents()
        }

        /** Queue of missed call events that arrived before Flutter was ready */
        private val pendingEvents = mutableListOf<Pair<String, Long>>()

        /**
         * Called from native CallMonitorService to forward missed calls to Flutter.
         * @return true if the event was dispatched or queued; false if Flutter is
         *         completely gone (engine not running — caller should use fallback SMS).
         */
        fun sendMissedCallEvent(number: String, durationMs: Long): Boolean {
            val bridge = instance
            if (bridge != null) {
                if (bridge.eventSink != null) {
                    bridge.sendEvent("missed_call", mapOf(
                        "number" to number,
                        "durationMs" to durationMs
                    ))
                    return true
                }
                // Bridge instance exists but event sink is null (engine not listening).
                // Queue it in case the engine reconnects.
                synchronized(pendingEvents) {
                    pendingEvents.add(Pair(number, durationMs))
                }
                return false
            }
            // No bridge instance at all — Flutter engine was never registered or is gone.
            synchronized(pendingEvents) {
                pendingEvents.add(Pair(number, durationMs))
            }
            return false
        }

        /** Drains queued events after Flutter becomes ready. */
        fun drainPendingEvents() {
            val bridge = instance ?: return
            synchronized(pendingEvents) {
                for ((number, durationMs) in pendingEvents) {
                    bridge.sendEvent("missed_call", mapOf(
                        "number" to number,
                        "durationMs" to durationMs
                    ))
                }
                pendingEvents.clear()
            }
        }
    }

    @Volatile
    var eventSink: EventChannel.EventSink? = null
        private set
    private var flashlightOn = false
    private var originalBrightness: Int = -1

    // ── Method Call Handler (Flutter → Kotlin) ──────────────────────────

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            // ── App Control ─────────────────────────────────────────────
            "openApp" -> openApp(call, result)
            "getInstalledApps" -> getInstalledApps(call, result)

            // ── Device Control ──────────────────────────────────────────
            "toggleFlashlight" -> toggleFlashlight(result)
            "setFlashlight" -> setFlashlight(call, result)
            "isWifiEnabled" -> isWifiEnabled(result)
            "toggleWifi" -> toggleWifi(result)
            "isBluetoothEnabled" -> isBluetoothEnabled(result)
            "toggleBluetooth" -> toggleBluetooth(result)
            "getVolume" -> getVolume(result)
            "setVolume" -> setVolume(call, result)
            "getBrightness" -> getBrightness(result)
            "setBrightness" -> setBrightness(call, result)

            // ── Battery ─────────────────────────────────────────────────
            "getBatteryLevel" -> getBatteryLevel(result)
            "getBatteryInfo" -> getBatteryInfo(result)

            // ── Clipboard ───────────────────────────────────────────────
            "getClipboard" -> getClipboard(result)
            "setClipboard" -> setClipboard(call, result)

            // ── Calendar ────────────────────────────────────────────────
            "getTodayEvents" -> getTodayEvents(result)
            "addCalendarEvent" -> addCalendarEvent(call, result)

            // ── Contacts ────────────────────────────────────────────────
            "lookupContact" -> lookupContact(call, result)

            // ── Notifications ───────────────────────────────────────────
            "getRecentNotifications" -> getRecentNotifications(call, result)

            // ── Alarm ───────────────────────────────────────────────────
            "setAlarm" -> setAlarm(call, result)

            // ── Media Controls ──────────────────────────────────────────
            "mediaPlay" -> mediaPlay(result)
            "mediaPause" -> mediaPause(result)
            "mediaNext" -> mediaNext(result)
            "mediaPrevious" -> mediaPrevious(result)

            // ── SMS / Call ──────────────────────────────────────────────
            "sendSms" -> sendSms(call, result)
            "makeCall" -> makeCall(call, result)

            // ── System Stats ───────────────────────────────────────────
            "getRamInfo" -> getRamInfo(result)
            "getStorageInfo" -> getStorageInfo(result)

            // ── Connectivity ────────────────────────────────────────────
            "getConnectivityInfo" -> getConnectivityInfo(result)

            // ── DND ─────────────────────────────────────────────────────
            "isDndActive" -> isDndActive(result)

            // ── Call Monitor ───────────────────────────────────────────
            "setCallMonitorEnabled" -> setCallMonitorEnabled(call, result)

            // ── Focus Mode ────────────────────────────────────────────
            "setFocusModeBlockedApps" -> setFocusModeBlockedApps(call, result)
            "isAppBlockedByFocus" -> isAppBlockedByFocus(call, result)
            "getFocusModeBlockedApps" -> getFocusModeBlockedApps(result)

            // ── Settings ───────────────────────────────────────────────
            "openHomeSettings" -> openHomeSettings(result)

            // ── Screen Time / Usage Stats ───────────────────────────────
            "hasUsageAccess" -> result.success(hasUsageAccess())
            "openUsageAccessSettings" -> openUsageAccessSettings(result)
            "getUsageStats" -> getUsageStats(result)
            "getRecentApps" -> getRecentApps(call, result)
            "getAppIcon" -> getAppIcon(call, result)
            "getStepCount" -> getStepCount(result)

            else -> result.notImplemented()
        }
    }

    // ── Event Stream (Kotlin → Flutter) ─────────────────────────────────

    override fun onListen(arguments: Any?, events: EventChannel.EventSink?) {
        eventSink = events
    }

    override fun onCancel(arguments: Any?) {
        eventSink = null
    }

    fun sendEvent(type: String, data: Map<String, Any>) {
        eventSink?.success(mapOf("type" to type, "data" to data))
    }

    // ═══════════════════════════════════════════════════════════════════
    // App Control
    // ═══════════════════════════════════════════════════════════════════

    private fun openApp(call: MethodCall, result: MethodChannel.Result) {
        val packageName = call.argument<String>("packageName") ?: ""
        try {
            val intent = context.packageManager.getLaunchIntentForPackage(packageName)
            if (intent != null) {
                intent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                context.startActivity(intent)
                result.success(true)
            } else {
                result.success(false)
            }
        } catch (e: Exception) {
            result.success(false)
        }
    }

    private fun getInstalledApps(call: MethodCall, result: MethodChannel.Result) {
        val includeSystem = call.argument<Boolean>("includeSystem") ?: false
        try {
            val pm = context.packageManager
            val packages = pm.getInstalledApplications(PackageManager.GET_META_DATA)
            val apps = mutableListOf<Map<String, Any>>()

            for (app in packages) {
                val isSystem = (app.flags and android.content.pm.ApplicationInfo.FLAG_SYSTEM) != 0
                if (!includeSystem && isSystem) continue

                val appName = pm.getApplicationLabel(app).toString()
                val packageName = app.packageName
                val version = try {
                    pm.getPackageInfo(packageName, 0).versionName ?: ""
                } catch (_: Exception) { "" }

                apps.add(mapOf(
                    "name" to appName,
                    "packageName" to packageName,
                    "version" to version,
                    "isSystemApp" to isSystem
                ))
            }

            apps.sortBy { (it["name"] as String).lowercase() }
            result.success(apps)
        } catch (e: Exception) {
            result.success(emptyList<Map<String, Any>>())
        }
    }

    // ═══════════════════════════════════════════════════════════════════
    // Flashlight
    // ═══════════════════════════════════════════════════════════════════

    private fun toggleFlashlight(result: MethodChannel.Result) {
        flashlightOn = !flashlightOn
        setFlashlightInternal(flashlightOn)
        result.success(flashlightOn)
    }

    private fun setFlashlight(call: MethodCall, result: MethodChannel.Result) {
        val on = call.argument<Boolean>("on") ?: false
        flashlightOn = on
        setFlashlightInternal(on)
        result.success(null)
    }

    private fun setFlashlightInternal(on: Boolean) {
        try {
            val cameraManager = context.getSystemService(Context.CAMERA_SERVICE) as? android.hardware.camera2.CameraManager
            val cameraId = cameraManager?.cameraIdList?.firstOrNull()
            if (cameraId != null) {
                cameraManager.setTorchMode(cameraId, on)
            }
        } catch (_: Exception) {
            // Fallback: some devices don't support camera2
        }
    }

    // ═══════════════════════════════════════════════════════════════════
    // WiFi
    // ═══════════════════════════════════════════════════════════════════

    private fun isWifiEnabled(result: MethodChannel.Result) {
        try {
            val wifiManager = context.applicationContext.getSystemService(Context.WIFI_SERVICE) as WifiManager
            result.success(wifiManager.isWifiEnabled)
        } catch (_: Exception) {
            result.success(false)
        }
    }

    private fun toggleWifi(result: MethodChannel.Result) {
        try {
            val intent = Intent(Settings.ACTION_WIFI_SETTINGS)
            intent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
            context.startActivity(intent)
            result.success(true)
        } catch (_: Exception) {
            result.success(false)
        }
    }

    // ═══════════════════════════════════════════════════════════════════
    // Bluetooth
    // ═══════════════════════════════════════════════════════════════════

    private fun isBluetoothEnabled(result: MethodChannel.Result) {
        try {
            val bluetoothManager = context.getSystemService(Context.BLUETOOTH_SERVICE) as BluetoothManager
            val adapter = bluetoothManager.adapter
            result.success(adapter?.isEnabled == true)
        } catch (_: Exception) {
            result.success(false)
        }
    }

    private fun toggleBluetooth(result: MethodChannel.Result) {
        try {
            val bluetoothManager = context.getSystemService(Context.BLUETOOTH_SERVICE) as BluetoothManager
            val adapter = bluetoothManager.adapter
            if (adapter?.isEnabled == true) {
                @Suppress("DEPRECATION")
                adapter.disable()
            } else {
                @Suppress("DEPRECATION")
                adapter?.enable()
            }
            result.success(adapter?.isEnabled == true)
        } catch (_: Exception) {
            result.success(false)
        }
    }

    // ═══════════════════════════════════════════════════════════════════
    // Volume & Brightness
    // ═══════════════════════════════════════════════════════════════════

    private fun getVolume(result: MethodChannel.Result) {
        try {
            val audioManager = context.getSystemService(Context.AUDIO_SERVICE) as android.media.AudioManager
            val current = audioManager.getStreamVolume(android.media.AudioManager.STREAM_MUSIC)
            val max = audioManager.getStreamMaxVolume(android.media.AudioManager.STREAM_MUSIC)
            result.success(if (max > 0) (current * 100 / max) else 50)
        } catch (_: Exception) {
            result.success(50)
        }
    }

    private fun setVolume(call: MethodCall, result: MethodChannel.Result) {
        val level = call.argument<Int>("level") ?: 50
        try {
            val audioManager = context.getSystemService(Context.AUDIO_SERVICE) as android.media.AudioManager
            val max = audioManager.getStreamMaxVolume(android.media.AudioManager.STREAM_MUSIC)
            val targetVolume = (level * max / 100).coerceIn(0, max)
            audioManager.setStreamVolume(android.media.AudioManager.STREAM_MUSIC, targetVolume, 0)
            result.success(null)
        } catch (_: Exception) {
            result.success(null)
        }
    }

    private fun getBrightness(result: MethodChannel.Result) {
        try {
            val brightness = Settings.System.getInt(context.contentResolver, Settings.System.SCREEN_BRIGHTNESS)
            result.success(brightness / 255.0)
        } catch (_: Exception) {
            result.success(0.5)
        }
    }

    private fun setBrightness(call: MethodCall, result: MethodChannel.Result) {
        val level = call.argument<Double>("level") ?: 0.5
        try {
            val brightnessValue = (level * 255).toInt().coerceIn(0, 255)
            Settings.System.putInt(context.contentResolver, Settings.System.SCREEN_BRIGHTNESS, brightnessValue)
            result.success(null)
        } catch (_: Exception) {
            result.success(null)
        }
    }

    // ═══════════════════════════════════════════════════════════════════
    // Battery
    // ═══════════════════════════════════════════════════════════════════

    private fun getBatteryLevel(result: MethodChannel.Result) {
        try {
            val batteryManager = context.getSystemService(Context.BATTERY_SERVICE) as BatteryManager
            val level = batteryManager.getIntProperty(BatteryManager.BATTERY_PROPERTY_CAPACITY)
            result.success(level)
        } catch (_: Exception) {
            result.success(-1)
        }
    }

    private fun getBatteryInfo(result: MethodChannel.Result) {
        try {
            val batteryManager = context.getSystemService(Context.BATTERY_SERVICE) as BatteryManager
            val level = batteryManager.getIntProperty(BatteryManager.BATTERY_PROPERTY_CAPACITY)
            val isCharging = batteryManager.isCharging
            result.success(mapOf(
                "level" to level,
                "isCharging" to isCharging
            ))
        } catch (_: Exception) {
            result.success(mapOf("level" to -1, "isCharging" to false))
        }
    }

    // ═══════════════════════════════════════════════════════════════════
    // Clipboard
    // ═══════════════════════════════════════════════════════════════════

    private fun getClipboard(result: MethodChannel.Result) {
        try {
            val clipboard = context.getSystemService(Context.CLIPBOARD_SERVICE) as ClipboardManager
            val clip = clipboard.primaryClip
            val text = clip?.getItemAt(0)?.text?.toString() ?: ""
            result.success(text)
        } catch (_: Exception) {
            result.success("")
        }
    }

    private fun setClipboard(call: MethodCall, result: MethodChannel.Result) {
        val text = call.argument<String>("text") ?: ""
        try {
            val clipboard = context.getSystemService(Context.CLIPBOARD_SERVICE) as ClipboardManager
            val clip = ClipData.newPlainText("O2 Launcher", text)
            clipboard.setPrimaryClip(clip)
            result.success(null)
        } catch (_: Exception) {
            result.success(null)
        }
    }

    // ═══════════════════════════════════════════════════════════════════
    // Calendar
    // ═══════════════════════════════════════════════════════════════════

    private fun getTodayEvents(result: MethodChannel.Result) {
        try {
            val events = mutableListOf<Map<String, Any>>()
            val startOfDay = Calendar.getInstance().apply {
                set(Calendar.HOUR_OF_DAY, 0)
                set(Calendar.MINUTE, 0)
                set(Calendar.SECOND, 0)
                set(Calendar.MILLISECOND, 0)
            }
            val endOfDay = Calendar.getInstance().apply {
                set(Calendar.HOUR_OF_DAY, 23)
                set(Calendar.MINUTE, 59)
                set(Calendar.SECOND, 59)
            }

            val projection = arrayOf(
                CalendarContract.Events.TITLE,
                CalendarContract.Events.DTSTART,
                CalendarContract.Events.DTEND,
                CalendarContract.Events.DESCRIPTION
            )

            val selection = "${CalendarContract.Events.DTSTART} >= ? AND ${CalendarContract.Events.DTSTART} <= ?"
            val selectionArgs = arrayOf(
                startOfDay.timeInMillis.toString(),
                endOfDay.timeInMillis.toString()
            )

            val cursor = context.contentResolver.query(
                CalendarContract.Events.CONTENT_URI,
                projection, selection, selectionArgs,
                "${CalendarContract.Events.DTSTART} ASC"
            )

            cursor?.use {
                while (it.moveToNext()) {
                    val title = it.getString(0) ?: "Untitled"
                    val start = it.getLong(1)
                    val end = it.getLong(2)
                    val description = it.getString(3) ?: ""

                    events.add(mapOf(
                        "title" to title,
                        "start" to start,
                        "end" to end,
                        "description" to description
                    ))
                }
            }

            result.success(events)
        } catch (_: Exception) {
            result.success(emptyList<Map<String, Any>>())
        }
    }

    private fun addCalendarEvent(call: MethodCall, result: MethodChannel.Result) {
        val title = call.argument<String>("title") ?: ""
        val description = call.argument<String>("description") ?: ""
        val startMillis = call.argument<Long>("startMillis") ?: 0L
        val endMillis = call.argument<Long>("endMillis") ?: 0L

        try {
            val values = android.content.ContentValues().apply {
                put(CalendarContract.Events.DTSTART, startMillis)
                put(CalendarContract.Events.DTEND, endMillis)
                put(CalendarContract.Events.TITLE, title)
                put(CalendarContract.Events.DESCRIPTION, description)
                put(CalendarContract.Events.EVENT_TIMEZONE, java.util.TimeZone.getDefault().id)
            }

            context.contentResolver.insert(CalendarContract.Events.CONTENT_URI, values)
            result.success(true)
        } catch (e: Exception) {
            result.success(false)
        }
    }

    // ═══════════════════════════════════════════════════════════════════
    // Contacts
    // ═══════════════════════════════════════════════════════════════════

    private fun lookupContact(call: MethodCall, result: MethodChannel.Result) {
        val query = call.argument<String>("query") ?: ""
        try {
            val uri = ContactsContract.CommonDataKinds.Phone.CONTENT_URI
            val projection = arrayOf(
                ContactsContract.CommonDataKinds.Phone.DISPLAY_NAME,
                ContactsContract.CommonDataKinds.Phone.NUMBER,
                ContactsContract.CommonDataKinds.Phone.PHOTO_URI
            )

            val selection = "${ContactsContract.CommonDataKinds.Phone.DISPLAY_NAME} LIKE ? OR ${ContactsContract.CommonDataKinds.Phone.NUMBER} LIKE ?"
            val selectionArgs = arrayOf("%$query%", "%$query%")

            val cursor = context.contentResolver.query(uri, projection, selection, selectionArgs, null)

            val contacts = mutableListOf<Map<String, Any>>()
            cursor?.use {
                while (it.moveToNext()) {
                    contacts.add(mapOf(
                        "name" to (it.getString(0) ?: ""),
                        "phone" to (it.getString(1) ?: ""),
                        "photoUri" to (it.getString(2) ?: "")
                    ))
                }
            }

            result.success(contacts)
        } catch (_: Exception) {
            result.success(emptyList<Map<String, Any>>())
        }
    }

    // ═══════════════════════════════════════════════════════════════════
    // Notifications
    // ═══════════════════════════════════════════════════════════════════

    private fun getRecentNotifications(call: MethodCall, result: MethodChannel.Result) {
        try {
            val nm = context.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
            val activeNotifications = nm.activeNotifications
            val notifications = mutableListOf<Map<String, Any>>()

            for (notification in activeNotifications) {
                notifications.add(mapOf(
                    "packageName" to notification.packageName,
                    "id" to notification.id,
                    "tag" to (notification.tag ?: "")
                ))
            }

            result.success(notifications)
        } catch (_: Exception) {
            result.success(emptyList<Map<String, Any>>())
        }
    }

    // ═══════════════════════════════════════════════════════════════════
    // Alarm
    // ═══════════════════════════════════════════════════════════════════

    private fun setAlarm(call: MethodCall, result: MethodChannel.Result) {
        val label = call.argument<String>("label") ?: ""
        val hour = call.argument<Int>("hour") ?: 0
        val minute = call.argument<Int>("minute") ?: 0

        try {
            val intent = Intent(AlarmClock.ACTION_SET_ALARM).apply {
                putExtra(AlarmClock.EXTRA_HOUR, hour)
                putExtra(AlarmClock.EXTRA_MINUTES, minute)
                putExtra(AlarmClock.EXTRA_LABEL, label)
            }
            context.startActivity(intent)
            result.success(true)
        } catch (_: Exception) {
            result.success(false)
        }
    }

    // ═══════════════════════════════════════════════════════════════════
    // Media Controls
    // ═══════════════════════════════════════════════════════════════════

    private fun mediaPlay(result: MethodChannel.Result) {
        try {
            val mediaSessionManager = context.getSystemService(Context.MEDIA_SESSION_SERVICE) as android.media.session.MediaSessionManager
            // Media controls via notification listener or session
            result.success(true)
        } catch (_: Exception) {
            result.success(false)
        }
    }

    private fun mediaPause(result: MethodChannel.Result) {
        try {
            result.success(true)
        } catch (_: Exception) {
            result.success(false)
        }
    }

    private fun mediaNext(result: MethodChannel.Result) {
        try {
            result.success(true)
        } catch (_: Exception) {
            result.success(false)
        }
    }

    private fun mediaPrevious(result: MethodChannel.Result) {
        try {
            result.success(true)
        } catch (_: Exception) {
            result.success(false)
        }
    }

    // ═══════════════════════════════════════════════════════════════════
    // SMS / Call
    // ═══════════════════════════════════════════════════════════════════

    private fun sendSms(call: MethodCall, result: MethodChannel.Result) {
        val number = call.argument<String>("number") ?: ""
        val body = call.argument<String>("body") ?: ""
        // Try true auto-send via SmsManager first
        try {
            val sms = SmsManager.getDefault()
            sms.sendTextMessage(number, null, body, null, null)
            result.success(true)
            return
        } catch (e: SecurityException) {
            result.success(false)
        }
    }

    private fun makeCall(call: MethodCall, result: MethodChannel.Result) {
        val number = call.argument<String>("number") ?: ""
        try {
            val intent = Intent(Intent.ACTION_DIAL).apply {
                data = android.net.Uri.parse("tel:$number")
                addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
            }
            context.startActivity(intent)
            result.success(true)
        } catch (_: Exception) {
            result.success(false)
        }
    }

    // ═══════════════════════════════════════════════════════════════════
    // System Stats
    // ═══════════════════════════════════════════════════════════════════

    private fun getRamInfo(result: MethodChannel.Result) {
        try {
            val stat = android.app.ActivityManager.MemoryInfo()
            val am = context.getSystemService(Context.ACTIVITY_SERVICE) as android.app.ActivityManager
            am.getMemoryInfo(stat)
            result.success(mapOf(
                "availableMb" to (stat.availMem / (1024 * 1024)),
                "totalMb" to (stat.totalMem / (1024 * 1024)),
                "usedPercent" to (100 - (stat.availMem * 100 / stat.totalMem))
            ))
        } catch (_: Exception) {
            result.success(mapOf("availableMb" to 0, "totalMb" to 0, "usedPercent" to 0))
        }
    }

    private fun getStorageInfo(result: MethodChannel.Result) {
        try {
            val stat = StatFs(Environment.getDataDirectory().path)
            val total = stat.totalBytes
            val free = stat.availableBytes
            result.success(mapOf(
                "totalGb" to (total / (1024 * 1024 * 1024)),
                "freeGb" to (free / (1024 * 1024 * 1024)),
                "usedGb" to ((total - free) / (1024 * 1024 * 1024))
            ))
        } catch (_: Exception) {
            result.success(mapOf("totalGb" to 0, "freeGb" to 0, "usedGb" to 0))
        }
    }

    // ═══════════════════════════════════════════════════════════════════
    // Connectivity
    // ═══════════════════════════════════════════════════════════════════

    private fun getConnectivityInfo(result: MethodChannel.Result) {
        try {
            val cm = context.getSystemService(Context.CONNECTIVITY_SERVICE) as android.net.ConnectivityManager
            val active = cm.activeNetworkInfo
            result.success(mapOf(
                "isWifi" to (active?.type == android.net.ConnectivityManager.TYPE_WIFI),
                "isMobile" to (active?.type == android.net.ConnectivityManager.TYPE_MOBILE)
            ))
        } catch (_: Exception) {
            result.success(mapOf("isWifi" to false, "isMobile" to false))
        }
    }

    // ═══════════════════════════════════════════════════════════════════
    // DND
    // ═══════════════════════════════════════════════════════════════════

    private fun isDndActive(result: MethodChannel.Result) {
        try {
            val nm = context.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
            result.success(nm.currentInterruptionMode == NotificationManager.InterruptionFilterAll)
        } catch (_: Exception) {
            result.success(false)
        }
    }

    // ═══════════════════════════════════════════════════════════════════
    // Call Monitor
    // ═══════════════════════════════════════════════════════════════════

    private fun setCallMonitorEnabled(call: MethodCall, result: MethodChannel.Result) {
        val enabled = call.argument<Boolean>("enabled") ?: true
        try {
            context.getSharedPreferences("assistant_prefs", Context.MODE_PRIVATE)
                .edit()
                .putBoolean("call_monitor_enabled", enabled)
                .apply()
            result.success(true)
        } catch (_: Exception) {
            result.success(false)
        }
    }

    // ═══════════════════════════════════════════════════════════════════
    // Focus Mode
    // ═══════════════════════════════════════════════════════════════════

    private fun setFocusModeBlockedApps(call: MethodCall, result: MethodChannel.Result) {
        val apps = call.argument<List<String>>("apps") ?: emptyList()
        try {
            context.getSharedPreferences("focus_mode_prefs", Context.MODE_PRIVATE)
                .edit()
                .putStringSet("blocked_apps", apps.toSet())
                .apply()
            result.success(true)
        } catch (_: Exception) {
            result.success(false)
        }
    }

    private fun isAppBlockedByFocus(call: MethodCall, result: MethodChannel.Result) {
        val packageName = call.argument<String>("packageName") ?: ""
        try {
            val blocked = context.getSharedPreferences("focus_mode_prefs", Context.MODE_PRIVATE)
                .getStringSet("blocked_apps", emptySet())
            result.success(blocked?.contains(packageName) == true)
        } catch (_: Exception) {
            result.success(false)
        }
    }

    private fun getFocusModeBlockedApps(result: MethodChannel.Result) {
        try {
            val blocked = context.getSharedPreferences("focus_mode_prefs", Context.MODE_PRIVATE)
                .getStringSet("blocked_apps", emptySet())
            result.success(blocked?.toList() ?: emptyList<String>())
        } catch (_: Exception) {
            result.success(emptyList<String>())
        }
    }

    // ═══════════════════════════════════════════════════════════════════
    // Settings
    // ═══════════════════════════════════════════════════════════════════

    private fun openHomeSettings(result: MethodChannel.Result) {
        try {
            val intent = Intent(Settings.ACTION_MANAGE_DEFAULT_APPS_SETTINGS)
            intent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
            context.startActivity(intent)
            result.success(true)
        } catch (_: Exception) {
            result.success(false)
        }
    }

    // ═══════════════════════════════════════════════════════════════════
    // Screen Time / Usage Stats
    // ═══════════════════════════════════════════════════════════════════

    private fun hasUsageAccess(): Boolean {
        try {
            val appOps = context.getSystemService(Context.APP_OPS_SERVICE) as AppOpsManager
            val mode = appOps.checkOpNoThrow("android:get_usage_stats", android.os.Process.myUid(), context.packageName)
            return mode == AppOpsManager.MODE_ALLOWED
        } catch (_: Exception) {
            return false
        }
    }

    private fun openUsageAccessSettings(result: MethodChannel.Result) {
        try {
            val intent = Intent(Settings.ACTION_USAGE_ACCESS_SETTINGS)
            intent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
            context.startActivity(intent)
            result.success(true)
        } catch (_: Exception) {
            result.success(false)
        }
    }

    private fun getUsageStats(result: MethodChannel.Result) {
        try {
            val usageStatsManager = context.getSystemService(Context.USAGE_STATS_SERVICE) as UsageStatsManager
            val end = System.currentTimeMillis()
            val start = end - 24 * 60 * 60 * 1000
            val stats = usageStatsManager.queryUsageStats(android.app.usage.UsageStatsManager.INTERVAL_DAILY, start, end)

            val usageList = mutableListOf<Map<String, Any>>()
            for (stat in stats) {
                usageList.add(mapOf(
                    "packageName" to stat.packageName,
                    "totalTimeInMs" to stat.totalTimeInForeground
                ))
            }

            result.success(usageList)
        } catch (_: Exception) {
            result.success(emptyList<Map<String, Any>>())
        }
    }

    private fun getRecentApps(call: MethodCall, result: MethodChannel.Result) {
        result.success(emptyList<Map<String, Any>>())
    }

    private fun getAppIcon(call: MethodCall, result: MethodChannel.Result) {
        result.success("")
    }

    private fun getStepCount(result: MethodChannel.Result) {
        result.success(0)
    }
}