package com.example.anime_waifu

import android.app.AlarmManager
import android.app.NotificationManager
import android.app.PendingIntent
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

        fun register(flutterEngine: FlutterEngine, context: Context) {
            val bridge = Bridge(context)

            MethodChannel(flutterEngine.dartExecutor.binaryMessenger, METHOD_CHANNEL)
                .setMethodCallHandler(bridge)

            EventChannel(flutterEngine.dartExecutor.binaryMessenger, EVENT_CHANNEL)
                .setStreamHandler(bridge)
        }
    }

    private var eventSink: EventChannel.EventSink? = null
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

            // ── Settings ───────────────────────────────────────────────
            "openHomeSettings" -> openHomeSettings(result)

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

    private fun sendEvent(type: String, data: Map<String, Any>) {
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
                adapter.disable()
            } else {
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
}
