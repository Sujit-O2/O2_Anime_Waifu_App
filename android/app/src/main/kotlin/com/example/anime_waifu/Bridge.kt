package com.example.anime_waifu

import android.app.AlarmManager
import android.app.AppOpsManager
import android.app.NotificationManager
import android.app.PendingIntent
import android.app.usage.UsageStatsManager
import android.content.ComponentName
import android.content.pm.PackageManager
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
        val start = call.argument<Long>("start") ?: System.currentTimeMillis()
        val end = call.argument<Long>("end") ?: (start + 3600000) // Default 1 hour
        val description = call.argument<String>("description") ?: ""

        try {
            val intent = Intent(Intent.ACTION_INSERT).apply {
                data = CalendarContract.Events.CONTENT_URI
                putExtra(CalendarContract.Events.TITLE, title)
                putExtra(CalendarContract.Events.DESCRIPTION, description)
                putExtra(CalendarContract.EXTRA_EVENT_BEGIN_TIME, start)
                putExtra(CalendarContract.EXTRA_EVENT_END_TIME, end)
                addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
            }
            context.startActivity(intent)
            result.success(true)
        } catch (_: Exception) {
            result.success(false)
        }
    }

    // ═══════════════════════════════════════════════════════════════════
    // Contacts
    // ═══════════════════════════════════════════════════════════════════

    private fun lookupContact(call: MethodCall, result: MethodChannel.Result) {
        val name = call.argument<String>("name") ?: ""
        try {
            val contacts = mutableListOf<Map<String, String>>()
            val cursor = context.contentResolver.query(
                ContactsContract.CommonDataKinds.Phone.CONTENT_URI,
                arrayOf(
                    ContactsContract.CommonDataKinds.Phone.DISPLAY_NAME,
                    ContactsContract.CommonDataKinds.Phone.NUMBER
                ),
                "${ContactsContract.CommonDataKinds.Phone.DISPLAY_NAME} LIKE ?",
                arrayOf("%$name%"),
                null
            )

            cursor?.use {
                while (it.moveToNext()) {
                    val contactName = it.getString(0) ?: ""
                    val phone = it.getString(1) ?: ""
                    contacts.add(mapOf(
                        "name" to contactName,
                        "phone" to phone,
                        "email" to ""
                    ))
                }
            }

            result.success(contacts)
        } catch (_: Exception) {
            result.success(emptyList<Map<String, String>>())
        }
    }

    // ═══════════════════════════════════════════════════════════════════
    // Notifications
    // ═══════════════════════════════════════════════════════════════════

    private fun getRecentNotifications(call: MethodCall, result: MethodChannel.Result) {
        // Requires NotificationListenerService permission
        // Falls back to empty list if not granted
        result.success(emptyList<Map<String, Any>>())
    }

    // ═══════════════════════════════════════════════════════════════════
    // Alarm
    // ═══════════════════════════════════════════════════════════════════

    private fun setAlarm(call: MethodCall, result: MethodChannel.Result) {
        val hour = call.argument<Int>("hour") ?: 7
        val minute = call.argument<Int>("minute") ?: 0
        val label = call.argument<String>("label") ?: "O2 Alarm"

        try {
            val intent = Intent(AlarmClock.ACTION_SET_ALARM).apply {
                putExtra(AlarmClock.EXTRA_HOUR, hour)
                putExtra(AlarmClock.EXTRA_MINUTES, minute)
                putExtra(AlarmClock.EXTRA_MESSAGE, label)
                putExtra(AlarmClock.EXTRA_SKIP_UI, true)
                addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
            }
            context.startActivity(intent)
            result.success(true)
        } catch (_: Exception) {
            result.success(false)
        }
    }

    // ═══════════════════════════════════════════════════════════════════
    // Media Controls (via broadcast intent)
    // ═══════════════════════════════════════════════════════════════════

    private fun mediaPlay(result: MethodChannel.Result) {
        sendMediaCommand(android.view.KeyEvent.KEYCODE_MEDIA_PLAY)
        result.success(null)
    }

    private fun mediaPause(result: MethodChannel.Result) {
        sendMediaCommand(android.view.KeyEvent.KEYCODE_MEDIA_PAUSE)
        result.success(null)
    }

    private fun mediaNext(result: MethodChannel.Result) {
        sendMediaCommand(android.view.KeyEvent.KEYCODE_MEDIA_NEXT)
        result.success(null)
    }

    private fun mediaPrevious(result: MethodChannel.Result) {
        sendMediaCommand(android.view.KeyEvent.KEYCODE_MEDIA_PREVIOUS)
        result.success(null)
    }

    private fun sendMediaCommand(keyCode: Int) {
        try {
            val intent = Intent(Intent.ACTION_MEDIA_BUTTON).apply {
                putExtra(Intent.EXTRA_KEY_EVENT, android.view.KeyEvent(
                    android.view.KeyEvent.ACTION_DOWN, keyCode
                ))
            }
            context.sendBroadcast(intent)
        } catch (_: Exception) {}
    }

    // ═══════════════════════════════════════════════════════════════════
    // SMS / Call
    // ═══════════════════════════════════════════════════════════════════

    private fun sendSms(call: MethodCall, result: MethodChannel.Result) {
        val number = call.argument<String>("number") ?: ""
        val body = call.argument<String>("body") ?: ""
        // Try true auto-send via SmsManager first
        try {
            val smsManager = SmsManager.getDefault()
            smsManager.sendTextMessage(number, null, body, null, null)
            result.success(true)
            return
        } catch (_: SecurityException) {
            // SEND_SMS not granted — fall through
        } catch (_: Exception) {
            // Not default SMS app or other error — fall through
        }
        // Fallback: open SMS app with message pre-filled
        try {
            val intent = Intent(Intent.ACTION_SENDTO).apply {
                data = android.net.Uri.parse("smsto:$number")
                putExtra("sms_body", body)
                addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
            }
            context.startActivity(intent)
            result.success(true)
        } catch (_: Exception) {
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
    // System Stats (RAM / Storage)
    // ═══════════════════════════════════════════════════════════════════

    private fun getRamInfo(result: MethodChannel.Result) {
        try {
            val mi = android.app.ActivityManager.MemoryInfo()
            val am = context.getSystemService(Context.ACTIVITY_SERVICE) as android.app.ActivityManager
            am.getMemoryInfo(mi)
            val totalMb = mi.totalMem / (1024 * 1024)
            val availableMb = mi.availMem / (1024 * 1024)
            val usedMb = totalMb - availableMb
            val usedPercent = if (totalMb > 0) usedMb.toDouble() / totalMb.toDouble() else 0.0
            result.success(mapOf(
                "totalMb" to totalMb.toInt(),
                "usedMb" to usedMb.toInt(),
                "usedPercent" to usedPercent,
            ))
        } catch (_: Exception) {
            result.success(mapOf("totalMb" to 0, "usedMb" to 0, "usedPercent" to 0.0))
        }
    }

    private fun getStorageInfo(result: MethodChannel.Result) {
        try {
            val path = Environment.getDataDirectory()
            val stat = StatFs(path.path)
            val blockSize = stat.blockSizeLong
            val totalBlocks = stat.blockCountLong
            val availableBlocks = stat.availableBlocksLong
            val totalGb = (totalBlocks * blockSize) / (1024.0 * 1024.0 * 1024.0)
            val availableGb = (availableBlocks * blockSize) / (1024.0 * 1024.0 * 1024.0)
            val usedGb = totalGb - availableGb
            val usedPercent = if (totalGb > 0) usedGb / totalGb else 0.0
            result.success(mapOf(
                "totalGb" to java.lang.String.format("%.0f", totalGb).toInt(),
                "usedGb" to java.lang.String.format("%.1f", usedGb).toDouble(),
                "usedPercent" to usedPercent,
            ))
        } catch (_: Exception) {
            result.success(mapOf("totalGb" to 0, "usedGb" to 0.0, "usedPercent" to 0.0))
        }
    }

    // ═══════════════════════════════════════════════════════════════════
    // Connectivity
    // ═══════════════════════════════════════════════════════════════════

    private fun getConnectivityInfo(result: MethodChannel.Result) {
        try {
            val connectivityManager = context.getSystemService(Context.CONNECTIVITY_SERVICE) as android.net.ConnectivityManager
            val network = connectivityManager.activeNetwork
            val capabilities = network?.let { connectivityManager.getNetworkCapabilities(it) }

            val isConnected = capabilities != null
            val type = when {
                capabilities?.hasTransport(android.net.NetworkCapabilities.TRANSPORT_WIFI) == true -> "wifi"
                capabilities?.hasTransport(android.net.NetworkCapabilities.TRANSPORT_CELLULAR) == true -> "mobile"
                capabilities?.hasTransport(android.net.NetworkCapabilities.TRANSPORT_ETHERNET) == true -> "ethernet"
                else -> "unknown"
            }

            result.success(mapOf(
                "isConnected" to isConnected,
                "type" to type
            ))
        } catch (_: Exception) {
            result.success(mapOf("isConnected" to false, "type" to "unknown"))
        }
    }

    // ═══════════════════════════════════════════════════════════════════
    // DND
    // ═══════════════════════════════════════════════════════════════════

    private fun isDndActive(result: MethodChannel.Result) {
        try {
            val nm = context.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
                val filter = nm.currentInterruptionFilter
                val dnd = filter == NotificationManager.INTERRUPTION_FILTER_PRIORITY ||
                    filter == NotificationManager.INTERRUPTION_FILTER_ALARMS ||
                    filter == NotificationManager.INTERRUPTION_FILTER_NONE
                result.success(dnd)
            } else {
                result.success(false)
            }
        } catch (_: Exception) {
            result.success(false)
        }
    }

    // ═══════════════════════════════════════════════════════════════════
    // Call Monitor
    // ═══════════════════════════════════════════════════════════════════

    private fun setCallMonitorEnabled(call: MethodCall, result: MethodChannel.Result) {
        try {
            val enabled = call.argument<Boolean>("enabled") ?: true
            context.getSharedPreferences("assistant_prefs", Context.MODE_PRIVATE)
                .edit()
                .putBoolean("call_monitor_enabled", enabled)
                .apply()
            result.success(true)
        } catch (e: Exception) {
            result.success(false)
        }
    }

    // ═══════════════════════════════════════════════════════════════════
    // Focus Mode
    // ═══════════════════════════════════════════════════════════════════

    private val focusPrefs get() = context.getSharedPreferences("focus_prefs", Context.MODE_PRIVATE)

    /** Stores the list of blocked app packages for focus mode. */
    private fun setFocusModeBlockedApps(call: MethodCall, result: MethodChannel.Result) {
        try {
            val packages = call.argument<List<String>>("packages") ?: emptyList()
            focusPrefs.edit().putStringSet("blocked_apps", packages.toSet()).apply()
            result.success(true)
        } catch (e: Exception) {
            result.success(false)
        }
    }

    /** Returns true if the given package is blocked by focus mode. */
    private fun isAppBlockedByFocus(call: MethodCall, result: MethodChannel.Result) {
        try {
            val pkg = call.argument<String>("packageName") ?: ""
            val blocked = focusPrefs.getStringSet("blocked_apps", emptySet()) ?: emptySet()
            result.success(blocked.contains(pkg))
        } catch (e: Exception) {
            result.success(false)
        }
    }

    /** Returns the current list of blocked app packages. */
    private fun getFocusModeBlockedApps(result: MethodChannel.Result) {
        try {
            val blocked = focusPrefs.getStringSet("blocked_apps", emptySet()) ?: emptySet()
            result.success(blocked.toList())
        } catch (e: Exception) {
            result.success(emptyList<String>())
        }
    }

    // ═══════════════════════════════════════════════════════════════════
    // Settings
    // ═══════════════════════════════════════════════════════════════════

    private fun openHomeSettings(result: MethodChannel.Result) {
        try {
            val intent = Intent(Settings.ACTION_HOME_SETTINGS).apply {
                addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
            }
            context.startActivity(intent)
            result.success(true)
        } catch (_: Exception) {
            // Fallback: open general settings
            try {
                val intent = Intent(Settings.ACTION_SETTINGS).apply {
                    addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                }
                context.startActivity(intent)
                result.success(true)
            } catch (_: Exception) {
                result.success(false)
            }
        }
    }

    // ═══════════════════════════════════════════════════════════════════
    // Screen Time / Usage Stats
    // ═══════════════════════════════════════════════════════════════════

    /** Returns true if the user has granted PACKAGE_USAGE_STATS access. */
    private fun hasUsageAccess(): Boolean {
        return try {
            val appOps = context.getSystemService(Context.APP_OPS_SERVICE) as AppOpsManager
            val mode = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
                appOps.unsafeCheckOpNoThrow(
                    AppOpsManager.OPSTR_GET_USAGE_STATS,
                    android.os.Process.myUid(),
                    context.packageName
                )
            } else {
                @Suppress("DEPRECATION")
                appOps.checkOpNoThrow(
                    AppOpsManager.OPSTR_GET_USAGE_STATS,
                    android.os.Process.myUid(),
                    context.packageName
                )
            }
            mode == AppOpsManager.MODE_ALLOWED
        } catch (_: Exception) {
            false
        }
    }

    private fun openUsageAccessSettings(result: MethodChannel.Result) {
        try {
            val intent = Intent(Settings.ACTION_USAGE_ACCESS_SETTINGS).apply {
                addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
            }
            context.startActivity(intent)
            result.success(true)
        } catch (_: Exception) {
            result.success(false)
        }
    }

    /**
     * Returns real screen-time usage:
     *  - hasPermission: whether usage access is granted
     *  - todayMs: total foreground time today (ms)
     *  - daily: 7 entries (6 days ago … today) of total foreground ms per day
     *  - apps: per-app foreground time today, sorted descending (most used first)
     */
    private fun getUsageStats(result: MethodChannel.Result) {
        try {
            if (!hasUsageAccess()) {
                result.success(mapOf(
                    "hasPermission" to false,
                    "todayMs" to 0L,
                    "daily" to List(7) { 0L },
                    "apps" to emptyList<Map<String, Any>>()
                ))
                return
            }

            val usm = context.getSystemService(Context.USAGE_STATS_SERVICE) as UsageStatsManager
            val pm = context.packageManager

            // 7-day daily totals (index 0 = 6 days ago … index 6 = today)
            val daily = mutableListOf<Long>()
            for (i in 6 downTo 0) {
                val dayStart = Calendar.getInstance().apply {
                    add(Calendar.DAY_OF_YEAR, -i)
                    set(Calendar.HOUR_OF_DAY, 0)
                    set(Calendar.MINUTE, 0)
                    set(Calendar.SECOND, 0)
                    set(Calendar.MILLISECOND, 0)
                }
                val dayEnd = (dayStart.clone() as Calendar).apply {
                    add(Calendar.DAY_OF_YEAR, 1)
                }
                val stats = usm.queryAndAggregateUsageStats(
                    dayStart.timeInMillis,
                    minOf(dayEnd.timeInMillis, System.currentTimeMillis())
                )
                var total = 0L
                for (u in stats.values) total += u.totalTimeInForeground
                daily.add(total)
            }

            // Today's per-app breakdown
            val todayStart = Calendar.getInstance().apply {
                set(Calendar.HOUR_OF_DAY, 0)
                set(Calendar.MINUTE, 0)
                set(Calendar.SECOND, 0)
                set(Calendar.MILLISECOND, 0)
            }
            val now = System.currentTimeMillis()
            val todayStats = usm.queryAndAggregateUsageStats(todayStart.timeInMillis, now)

            var todayMs = 0L
            val apps = mutableListOf<Map<String, Any>>()
            for ((pkg, u) in todayStats) {
                val ms = u.totalTimeInForeground
                if (ms <= 0L) continue
                todayMs += ms
                val label = try {
                    val ai = pm.getApplicationInfo(pkg, 0)
                    pm.getApplicationLabel(ai).toString()
                } catch (_: Exception) {
                    pkg
                }
                apps.add(mapOf(
                    "name" to label,
                    "packageName" to pkg,
                    "ms" to ms
                ))
            }

            // Sort descending — most used first
            apps.sortByDescending { it["ms"] as Long }

            result.success(mapOf(
                "hasPermission" to true,
                "todayMs" to todayMs,
                "daily" to daily,
                "apps" to apps.take(15)
            ))
        } catch (_: Exception) {
            result.success(mapOf(
                "hasPermission" to false,
                "todayMs" to 0L,
                "daily" to List(7) { 0L },
                "apps" to emptyList<Map<String, Any>>()
            ))
        }
    }

    /**
     * Returns the most recently used launchable apps, sorted by last-used
     * time (most recent first). Requires usage access; falls back to an
     * empty list otherwise so the caller can use its own fallback.
     */
    private fun getRecentApps(call: MethodCall, result: MethodChannel.Result) {
        val limit = call.argument<Int>("limit") ?: 8
        try {
            if (!hasUsageAccess()) {
                result.success(emptyList<Map<String, Any>>())
                return
            }
            val usm = context.getSystemService(Context.USAGE_STATS_SERVICE) as UsageStatsManager
            val pm = context.packageManager
            val now = System.currentTimeMillis()
            val start = now - 1000L * 60 * 60 * 24 * 3 // last 3 days

            val stats = usm.queryUsageStats(UsageStatsManager.INTERVAL_BEST, start, now)
                ?: emptyList()

            // Keep the most recent record per package
            val latest = HashMap<String, Long>()
            for (u in stats) {
                if (u.lastTimeUsed <= 0L) continue
                val prev = latest[u.packageName] ?: 0L
                if (u.lastTimeUsed > prev) latest[u.packageName] = u.lastTimeUsed
            }

            val sorted = latest.entries
                .sortedByDescending { it.value }

            val apps = mutableListOf<Map<String, Any>>()
            for (entry in sorted) {
                val pkg = entry.key
                if (pkg == context.packageName) continue
                // Only launchable apps
                if (pm.getLaunchIntentForPackage(pkg) == null) continue
                val label = try {
                    pm.getApplicationLabel(pm.getApplicationInfo(pkg, 0)).toString()
                } catch (_: Exception) {
                    continue
                }
                apps.add(mapOf(
                    "name" to label,
                    "packageName" to pkg,
                    "lastUsed" to entry.value
                ))
                if (apps.size >= limit) break
            }
            result.success(apps)
        } catch (_: Exception) {
            result.success(emptyList<Map<String, Any>>())
        }
    }

    /**
     * Returns the app launcher icon as PNG bytes for the given package,
     * or null if it can't be resolved.
     */
    private fun getAppIcon(call: MethodCall, result: MethodChannel.Result) {
        val pkg = call.argument<String>("packageName") ?: ""
        try {
            val pm = context.packageManager
            val drawable = pm.getApplicationIcon(pkg)
            val size = 96
            val bitmap = if (drawable is android.graphics.drawable.BitmapDrawable && drawable.bitmap != null) {
                android.graphics.Bitmap.createScaledBitmap(drawable.bitmap, size, size, true)
            } else {
                val bmp = android.graphics.Bitmap.createBitmap(
                    size, size, android.graphics.Bitmap.Config.ARGB_8888
                )
                val canvas = android.graphics.Canvas(bmp)
                drawable.setBounds(0, 0, canvas.width, canvas.height)
                drawable.draw(canvas)
                bmp
            }
            val stream = java.io.ByteArrayOutputStream()
            bitmap.compress(android.graphics.Bitmap.CompressFormat.PNG, 100, stream)
            result.success(stream.toByteArray())
        } catch (_: Exception) {
            result.success(null)
        }
    }

    // ═══════════════════════════════════════════════════════════════════
    // Step Counter
    // ═══════════════════════════════════════════════════════════════════

    /**
     * Reads the hardware step-counter sensor (cumulative steps since last
     * device boot). Returns -1 if the sensor is missing or no reading
     * arrives within the timeout. The caller computes "today's" steps by
     * tracking a daily baseline.
     */
    private fun getStepCount(result: MethodChannel.Result) {
        try {
            val sm = context.getSystemService(Context.SENSOR_SERVICE)
                as android.hardware.SensorManager
            val sensor = sm.getDefaultSensor(android.hardware.Sensor.TYPE_STEP_COUNTER)
            if (sensor == null) {
                result.success(-1)
                return
            }
            var delivered = false
            val handler = android.os.Handler(android.os.Looper.getMainLooper())
            val listener = object : android.hardware.SensorEventListener {
                override fun onSensorChanged(event: android.hardware.SensorEvent) {
                    if (delivered) return
                    delivered = true
                    val steps = event.values.firstOrNull()?.toInt() ?: -1
                    sm.unregisterListener(this)
                    result.success(steps)
                }

                override fun onAccuracyChanged(
                    sensor: android.hardware.Sensor?,
                    accuracy: Int
                ) {}
            }
            sm.registerListener(
                listener,
                sensor,
                android.hardware.SensorManager.SENSOR_DELAY_UI
            )
            // Fallback if the sensor doesn't fire promptly.
            handler.postDelayed({
                if (!delivered) {
                    delivered = true
                    sm.unregisterListener(listener)
                    result.success(-1)
                }
            }, 2500)
        } catch (_: Exception) {
            result.success(-1)
        }
    }
}
