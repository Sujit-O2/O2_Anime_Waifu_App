package com.example.anime_waifu

import android.app.AppOpsManager
import android.app.NotificationManager
import android.app.PendingIntent
import android.app.usage.UsageStatsManager
import android.hardware.Sensor
import android.hardware.SensorEvent
import android.hardware.SensorEventListener
import android.hardware.SensorManager
import android.content.ClipData
import android.content.ClipboardManager
import android.content.ContentValues
import android.content.Context
import android.content.Intent
import android.app.Activity
import android.content.pm.PackageManager
import android.Manifest
import androidx.core.content.ContextCompat
import androidx.core.app.ActivityCompat
import android.net.NetworkCapabilities
import android.net.Uri
import android.net.wifi.WifiManager
import android.bluetooth.BluetoothManager
import android.media.AudioManager
import android.os.BatteryManager
import android.os.Build
import android.os.Environment
import android.os.Handler
import android.os.Looper
import android.os.StatFs
import android.provider.AlarmClock
import android.provider.CalendarContract
import android.provider.ContactsContract
import android.telephony.SmsManager
import android.provider.Settings
import androidx.core.app.NotificationCompat
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import android.view.KeyEvent
import android.graphics.Bitmap
import android.graphics.Canvas
import android.graphics.Paint
import android.graphics.Path
import android.graphics.Rect
import android.graphics.RectF
import android.graphics.drawable.AdaptiveIconDrawable
import android.graphics.drawable.BitmapDrawable
import android.graphics.drawable.Drawable
import java.io.ByteArrayOutputStream
import java.io.File
import java.util.*
import org.json.JSONObject

class Bridge(private val context: Context) : MethodChannel.MethodCallHandler, EventChannel.StreamHandler {

    companion object {
        private const val METHOD_CHANNEL = "com.o2launcher/bridge"
        private const val EVENT_CHANNEL = "com.o2launcher/bridge_events"
        var instance: Bridge? = null
            private set

        /// Activity reference used to request runtime permissions.
        var activityRef: Activity? = null
            private set

        /** Request code for call-monitor permission grant. */
        const val REQ_CALL_PERMS = 9001
        /** Request code for auto-answer permission grant. */
        const val REQ_AA_PERMS = 9002

        private var pendingPermResult: MethodChannel.Result? = null
        private var pendingPermPerms: List<String>? = null
        private var pendingAaResult: MethodChannel.Result? = null
        private var pendingAaPerms: List<String>? = null

        /** Forward permission results from the host Activity to pending calls. */
        fun onRequestPermissionsResult(requestCode: Int, grantResults: IntArray) {
            val act = activityRef ?: return
            if (requestCode == REQ_CALL_PERMS) {
                val result = pendingPermResult ?: return
                val perms = pendingPermPerms ?: emptyList()
                pendingPermResult = null
                pendingPermPerms = null
                result.success(
                    perms.associateWith { p ->
                        ContextCompat.checkSelfPermission(act, p) == PackageManager.PERMISSION_GRANTED
                    }
                )
            } else if (requestCode == REQ_AA_PERMS) {
                val result = pendingAaResult ?: return
                val perms = pendingAaPerms ?: emptyList()
                pendingAaResult = null
                pendingAaPerms = null
                result.success(
                    perms.associateWith { p ->
                        ContextCompat.checkSelfPermission(act, p) == PackageManager.PERMISSION_GRANTED
                    }
                )
            }
        }

        fun register(flutterEngine: FlutterEngine, context: Context, activity: Activity) {
            val bridge = Bridge(context)
            instance = bridge
            activityRef = activity
            MethodChannel(flutterEngine.dartExecutor.binaryMessenger, METHOD_CHANNEL)
                .setMethodCallHandler(bridge)
            EventChannel(flutterEngine.dartExecutor.binaryMessenger, EVENT_CHANNEL)
                .setStreamHandler(bridge)
            drainPendingEvents()
        }

        private val pendingEvents = mutableListOf<Pair<String, Long>>()

        fun sendMissedCallEvent(number: String, durationMs: Long): Boolean {
            val bridge = instance
            if (bridge != null && bridge.eventSink != null) {
                bridge.sendEvent("missed_call", mapOf("number" to number, "durationMs" to durationMs))
                return true
            }
            synchronized(pendingEvents) {
                pendingEvents.add(Pair(number, durationMs))
            }
            return false
        }

        fun drainPendingEvents() {
            val bridge = instance ?: return
            synchronized(pendingEvents) {
                for ((number, durationMs) in pendingEvents) {
                    bridge.sendEvent("missed_call", mapOf("number" to number, "durationMs" to durationMs))
                }
                pendingEvents.clear()
            }
        }

        /** Notifies Flutter when an auto-answered call becomes active/ends. */
        fun sendAutoAnswerEvent(state: String) {
            val bridge = instance
            if (bridge != null && bridge.eventSink != null) {
                bridge.sendEvent("auto_answer", mapOf("state" to state))
            }
        }

        /** Forwards the latest Black Box telemetry snapshot to Flutter. */
        fun sendBlackBoxEvent(snapshot: Map<String, Any>) {
            val bridge = instance
            if (bridge != null && bridge.eventSink != null) {
                bridge.sendEvent("black_box", snapshot)
            }
        }
    }

    @Volatile
    var eventSink: EventChannel.EventSink? = null
        private set
    private var flashlightOn = false

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "openApp" -> openApp(call, result)
            "getInstalledApps" -> getInstalledApps(call, result)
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
            "getBatteryLevel" -> getBatteryLevel(result)
            "getBatteryInfo" -> getBatteryInfo(result)
            "getClipboard" -> getClipboard(result)
            "setClipboard" -> setClipboard(call, result)
            "getTodayEvents" -> getTodayEvents(result)
            "addCalendarEvent" -> addCalendarEvent(call, result)
            "lookupContact" -> lookupContact(call, result)
            "getRecentNotifications" -> getRecentNotifications(call, result)
            "setAlarm" -> setAlarm(call, result)
            "mediaPlay" -> mediaPlay(result)
            "mediaPause" -> mediaPause(result)
            "mediaNext" -> mediaNext(result)
            "mediaPrevious" -> mediaPrevious(result)
            "sendSms" -> sendSms(call, result)
            "makeCall" -> makeCall(call, result)
            "getRamInfo" -> getRamInfo(result)
            "getStorageInfo" -> getStorageInfo(result)
            "getConnectivityInfo" -> getConnectivityInfo(result)
            "isDndActive" -> isDndActive(result)
            "setCallMonitorEnabled" -> setCallMonitorEnabled(call, result)
            "requestCallMonitorPermissions" -> requestCallMonitorPermissions(result)
            "checkCallMonitorPermissions" -> result.success(checkCallMonitorPermissions())
            "restartCallMonitor" -> restartCallMonitor(result)
            "openCallMonitorSettings" -> openCallMonitorSettings(result)
            "isNotificationListenerEnabled" -> result.success(isNotificationListenerEnabled())
            "openNotificationListenerSettings" -> openNotificationListenerSettings(result)
            "isAccessibilityServiceEnabled" -> result.success(AutoAnswerAccessibilityService.isAccessibilityEnabled(context))
            "openAccessibilitySettings" -> openAccessibilitySettings(result)
            "setAutoAnswerEnabled" -> {
                val on = call.argument<Boolean>("enabled") ?: false
                context.getSharedPreferences("assistant_prefs", Context.MODE_PRIVATE)
                    .edit().putBoolean("auto_answer_enabled", on).apply()
                result.success(true)
            }
            "setAutoAnswerDelayMs" -> {
                val ms = call.argument<Int>("ms") ?: 1500
                context.getSharedPreferences("assistant_prefs", Context.MODE_PRIVATE)
                    .edit().putLong("auto_answer_delay_ms", ms.toLong()).apply()
                result.success(true)
            }
            "setAutoAnswerContactsOnly" -> {
                val on = call.argument<Boolean>("enabled") ?: false
                context.getSharedPreferences("assistant_prefs", Context.MODE_PRIVATE)
                    .edit().putBoolean("auto_answer_contacts_only", on).apply()
                result.success(true)
            }
            "requestAutoAnswerPermissions" -> requestAutoAnswerPermissions(result)
            "startBlackBox" -> { BlackBoxService.start(context); result.success(true) }
            "stopBlackBox" -> { BlackBoxService.stop(context); result.success(true) }
            "isBlackBoxRunning" -> result.success(BlackBoxService.isRunning(context))
            "getBlackBoxLast" -> result.success(readLastBlackBox())
            "queryBlackBox" -> {
                val from = call.argument<Long>("from") ?: 0L
                val to = call.argument<Long>("to") ?: System.currentTimeMillis()
                val max = call.argument<Int>("maxPoints") ?: 600
                result.success(queryBlackBox(from, to, max))
            }
            "clearBlackBox" -> { clearBlackBox(); result.success(true) }
            "getAutoAnswerAnsweredCount" -> {
                val n = context.getSharedPreferences("assistant_prefs", Context.MODE_PRIVATE)
                    .getInt("auto_answer_answered_count", 0)
                result.success(n)
            }
            "simulateAutoAnswerMatch" -> {
                val raw = call.argument<List<Any>>("nodes")
                val nodes = (raw ?: emptyList()).mapNotNull { it as? Map<*, *> }.map { m ->
                    mapOf(
                        "text" to (m["text"] as? String),
                        "contentDescription" to (m["contentDescription"] as? String),
                        "viewIdResourceName" to (m["viewIdResourceName"] as? String),
                        "clickable" to (m["clickable"] as? Boolean ?: false)
                    )
                }
                result.success(simulateAutoAnswerMatch(nodes))
            }
            "setFocusModeBlockedApps" -> setFocusModeBlockedApps(call, result)
            "isAppBlockedByFocus" -> isAppBlockedByFocus(call, result)
            "getFocusModeBlockedApps" -> getFocusModeBlockedApps(result)
            "openHomeSettings" -> openHomeSettings(result)
            "hasUsageAccess" -> result.success(hasUsageAccess())
            "openUsageAccessSettings" -> openUsageAccessSettings(result)
            "getUsageStats" -> getUsageStats(result)
            "getRecentApps" -> getRecentApps(call, result)
            "getAppIcon" -> getAppIcon(call, result)
            "getStepCount" -> getStepCount(result)
            else -> result.notImplemented()
        }
    }

    override fun onListen(arguments: Any?, events: EventChannel.EventSink?) {
        eventSink = events
    }

    override fun onCancel(arguments: Any?) {
        eventSink = null
    }

    fun sendEvent(type: String, data: Map<String, Any>) {
        eventSink?.success(mapOf("type" to type, "data" to data))
    }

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
        // Default to true: a launcher should list every app the user can open,
        // including system apps like Play Store / Settings / Camera.
        val includeSystem = call.argument<Boolean>("includeSystem") ?: true
        val includeIcons = call.argument<Boolean>("includeIcons") ?: false
        try {
            val pm = context.packageManager
            val packages = pm.getInstalledApplications(PackageManager.GET_META_DATA)
            val apps = mutableListOf<Map<String, Any>>()
            for (app in packages) {
                val isSystem = (app.flags and android.content.pm.ApplicationInfo.FLAG_SYSTEM) != 0
                val hasLaunchIntent = pm.getLaunchIntentForPackage(app.packageName) != null
                if (!hasLaunchIntent) continue
                if (!includeSystem && isSystem) continue
                val appMap = mutableMapOf<String, Any>(
                    "name" to pm.getApplicationLabel(app).toString(),
                    "packageName" to app.packageName,
                    "version" to try { pm.getPackageInfo(app.packageName, 0).versionName ?: "" } catch (_: Exception) { "" },
                    "isSystemApp" to isSystem
                )
                if (includeIcons) {
                    drawableToPngBytes(app.loadIcon(pm))?.let { appMap["iconBytes"] = it }
                }
                apps.add(appMap)
            }
            apps.sortBy { (it["name"] as String).lowercase() }
            result.success(apps)
        } catch (e: Exception) {
            result.success(emptyList<Map<String, Any>>())
        }
    }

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
            cameraManager?.cameraIdList?.firstOrNull()?.let { cameraId ->
                cameraManager.setTorchMode(cameraId, on)
            }
        } catch (_: Exception) {}
    }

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

    private fun isBluetoothEnabled(result: MethodChannel.Result) {
        try {
            val adapter = (context.getSystemService(Context.BLUETOOTH_SERVICE) as BluetoothManager).adapter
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
            audioManager.setStreamVolume(android.media.AudioManager.STREAM_MUSIC, (level * max / 100).coerceIn(0, max), 0)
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
            Settings.System.putInt(context.contentResolver, Settings.System.SCREEN_BRIGHTNESS, (level * 255).toInt().coerceIn(0, 255))
            result.success(null)
        } catch (_: Exception) {
            result.success(null)
        }
    }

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
            result.success(mapOf(
                "level" to batteryManager.getIntProperty(BatteryManager.BATTERY_PROPERTY_CAPACITY),
                "isCharging" to batteryManager.isCharging
            ))
        } catch (_: Exception) {
            result.success(mapOf("level" to -1, "isCharging" to false))
        }
    }

    private fun getClipboard(result: MethodChannel.Result) {
        try {
            val clipboard = context.getSystemService(Context.CLIPBOARD_SERVICE) as ClipboardManager
            val clip = clipboard.primaryClip
            result.success(clip?.getItemAt(0)?.text?.toString() ?: "")
        } catch (_: Exception) {
            result.success("")
        }
    }

    private fun setClipboard(call: MethodCall, result: MethodChannel.Result) {
        val text = call.argument<String>("text") ?: ""
        try {
            val clipboard = context.getSystemService(Context.CLIPBOARD_SERVICE) as ClipboardManager
            clipboard.setPrimaryClip(ClipData.newPlainText("O2 Launcher", text))
            result.success(null)
        } catch (_: Exception) {
            result.success(null)
        }
    }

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
            val cursor = context.contentResolver.query(
                CalendarContract.Events.CONTENT_URI,
                arrayOf(CalendarContract.Events.TITLE, CalendarContract.Events.DTSTART, CalendarContract.Events.DTEND, CalendarContract.Events.DESCRIPTION),
                "${CalendarContract.Events.DTSTART} >= ? AND ${CalendarContract.Events.DTSTART} <= ?",
                arrayOf(startOfDay.timeInMillis.toString(), endOfDay.timeInMillis.toString()),
                "${CalendarContract.Events.DTSTART} ASC"
            )
            cursor?.use {
                while (it.moveToNext()) {
                    events.add(mapOf(
                        "title" to (it.getString(0) ?: "Untitled"),
                        "start" to it.getLong(1),
                        "end" to it.getLong(2),
                        "description" to (it.getString(3) ?: "")
                    ))
                }
            }
            result.success(events)
        } catch (_: Exception) {
            result.success(emptyList<Map<String, Any>>())
        }
    }

    private fun addCalendarEvent(call: MethodCall, result: MethodChannel.Result) {
        try {
            val values = ContentValues().apply {
                put(CalendarContract.Events.DTSTART, call.argument<Long>("startMillis") ?: 0L)
                put(CalendarContract.Events.DTEND, call.argument<Long>("endMillis") ?: 0L)
                put(CalendarContract.Events.TITLE, call.argument<String>("title") ?: "")
                put(CalendarContract.Events.DESCRIPTION, call.argument<String>("description") ?: "")
                put(CalendarContract.Events.EVENT_TIMEZONE, TimeZone.getDefault().id)
            }
            context.contentResolver.insert(CalendarContract.Events.CONTENT_URI, values)
            result.success(true)
        } catch (_: Exception) {
            result.success(false)
        }
    }

    private fun lookupContact(call: MethodCall, result: MethodChannel.Result) {
        val query = call.argument<String>("query") ?: ""
        try {
            val cursor = context.contentResolver.query(
                ContactsContract.CommonDataKinds.Phone.CONTENT_URI,
                arrayOf(ContactsContract.CommonDataKinds.Phone.DISPLAY_NAME, ContactsContract.CommonDataKinds.Phone.NUMBER, ContactsContract.CommonDataKinds.Phone.PHOTO_URI),
                "${ContactsContract.CommonDataKinds.Phone.DISPLAY_NAME} LIKE ? OR ${ContactsContract.CommonDataKinds.Phone.NUMBER} LIKE ?",
                arrayOf("%$query%", "%$query%"),
                null
            )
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

    private fun getRecentNotifications(call: MethodCall, result: MethodChannel.Result) {
        try {
            val nm = context.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
            val notifications = nm.activeNotifications.map { n ->
                mapOf("packageName" to n.packageName, "id" to n.id, "tag" to (n.tag ?: ""))
            }
            result.success(notifications)
        } catch (_: Exception) {
            result.success(emptyList<Map<String, Any>>())
        }
    }

    private fun setAlarm(call: MethodCall, result: MethodChannel.Result) {
        try {
            val intent = Intent(AlarmClock.ACTION_SET_ALARM).apply {
                putExtra(AlarmClock.EXTRA_HOUR, call.argument<Int>("hour") ?: 0)
                putExtra(AlarmClock.EXTRA_MINUTES, call.argument<Int>("minute") ?: 0)
                putExtra("android.intent.extra.ALARM_SEARCHABLE", call.argument<String>("label") ?: "")
            }
            context.startActivity(intent)
            result.success(true)
        } catch (_: Exception) {
            result.success(false)
        }
    }

    private fun dispatchMediaKey(keyCode: Int) {
        try {
            val am = context.getSystemService(Context.AUDIO_SERVICE) as AudioManager
            am.dispatchMediaKeyEvent(KeyEvent(KeyEvent.ACTION_DOWN, keyCode))
            am.dispatchMediaKeyEvent(KeyEvent(KeyEvent.ACTION_UP, keyCode))
        } catch (_: Exception) {}
    }

    private fun mediaPlay(result: MethodChannel.Result) {
        dispatchMediaKey(KeyEvent.KEYCODE_MEDIA_PLAY)
        result.success(true)
    }

    private fun mediaPause(result: MethodChannel.Result) {
        dispatchMediaKey(KeyEvent.KEYCODE_MEDIA_PAUSE)
        result.success(true)
    }

    private fun mediaNext(result: MethodChannel.Result) {
        dispatchMediaKey(KeyEvent.KEYCODE_MEDIA_NEXT)
        result.success(true)
    }

    private fun mediaPrevious(result: MethodChannel.Result) {
        dispatchMediaKey(KeyEvent.KEYCODE_MEDIA_PREVIOUS)
        result.success(true)
    }

    @Suppress("DEPRECATION")
    private fun sendSms(call: MethodCall, result: MethodChannel.Result) {
        val number = (call.argument<String>("number") ?: "").trim()
        val body = (call.argument<String>("body") ?: "").trim()
        if (number.isEmpty() || body.isEmpty()) {
            result.success(false)
            return
        }
        // Must have SEND_SMS runtime permission — return false so Dart can prompt
        if (ContextCompat.checkSelfPermission(context, Manifest.permission.SEND_SMS)
            != PackageManager.PERMISSION_GRANTED) {
            android.util.Log.w("Bridge", "sendSms: SEND_SMS not granted")
            result.success(false)
            return
        }
        try {
            val smsManager = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
                context.getSystemService(SmsManager::class.java)
            } else {
                SmsManager.getDefault()
            }
            if (smsManager == null) {
                result.success(false)
                return
            }
            // Use multipart for messages >160 chars — prevents silent truncation
            if (body.length > 160) {
                val parts = smsManager.divideMessage(body)
                smsManager.sendMultipartTextMessage(number, null, parts, null, null)
            } else {
                smsManager.sendTextMessage(number, null, body, null, null)
            }
            android.util.Log.i("Bridge", "SMS sent to $number (${body.length} chars)")
            result.success(true)
        } catch (e: SecurityException) {
            android.util.Log.w("Bridge", "sendSms SecurityException: ${e.message}")
            result.success(false)
        } catch (e: Exception) {
            android.util.Log.e("Bridge", "sendSms failed: ${e.message}", e)
            result.success(false)
        }
    }

    private fun makeCall(call: MethodCall, result: MethodChannel.Result) {
        try {
            context.startActivity(Intent(Intent.ACTION_DIAL, Uri.parse("tel:${call.argument<String>("number") ?: ""}")).apply {
                addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
            })
            result.success(true)
        } catch (_: Exception) {
            result.success(false)
        }
    }

    private fun getRamInfo(result: MethodChannel.Result) {
        try {
            val stat = android.app.ActivityManager.MemoryInfo()
            (context.getSystemService(Context.ACTIVITY_SERVICE) as android.app.ActivityManager).getMemoryInfo(stat)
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
            result.success(mapOf(
                "totalGb" to (total / (1024 * 1024 * 1024)),
                "freeGb" to (stat.availableBytes / (1024 * 1024 * 1024)),
                "usedGb" to ((total - stat.availableBytes) / (1024 * 1024 * 1024))
            ))
        } catch (_: Exception) {
            result.success(mapOf("totalGb" to 0, "freeGb" to 0, "usedGb" to 0))
        }
    }

    @Suppress("DEPRECATION")
    private fun getConnectivityInfo(result: MethodChannel.Result) {
        try {
            val cm = context.getSystemService(Context.CONNECTIVITY_SERVICE) as android.net.ConnectivityManager
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
                val activeNetwork = cm.activeNetwork
                val caps = cm.getNetworkCapabilities(activeNetwork)
                result.success(mapOf(
                    "isWifi" to (caps?.hasTransport(NetworkCapabilities.TRANSPORT_WIFI) == true),
                    "isMobile" to (caps?.hasTransport(NetworkCapabilities.TRANSPORT_CELLULAR) == true)
                ))
            } else {
                val active = cm.activeNetworkInfo
                result.success(mapOf(
                    "isWifi" to (active?.type == android.net.ConnectivityManager.TYPE_WIFI),
                    "isMobile" to (active?.type == android.net.ConnectivityManager.TYPE_MOBILE)
                ))
            }
        } catch (_: Exception) {
            result.success(mapOf("isWifi" to false, "isMobile" to false))
        }
    }

    private fun isDndActive(result: MethodChannel.Result) {
        try {
            val nm = context.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
                result.success(nm.currentInterruptionFilter != NotificationManager.INTERRUPTION_FILTER_ALL)
            } else {
                @Suppress("DEPRECATION")
                result.success(nm.isNotificationPolicyAccessGranted)
            }
        } catch (_: Exception) {
            result.success(false)
        }
    }

    private fun setCallMonitorEnabled(call: MethodCall, result: MethodChannel.Result) {
        try {
            context.getSharedPreferences("assistant_prefs", Context.MODE_PRIVATE)
                .edit().putBoolean("call_monitor_enabled", call.argument<Boolean>("enabled") ?: true).apply()
            result.success(true)
        } catch (_: Exception) {
            result.success(false)
        }
    }

    /**
     * Requests the runtime permissions required for call monitoring:
     * READ_PHONE_STATE, READ_CALL_LOG, SEND_SMS (and POST_NOTIFICATIONS on API 33+).
     * Returns a map of permission -> granted. If already granted, returns
     * immediately without prompting.
     */
    private fun requestCallMonitorPermissions(result: MethodChannel.Result) {
        val act = Bridge.activityRef
        if (act == null) {
            result.success(emptyMap<String, Boolean>())
            return
        }
        val perms = mutableListOf(
            Manifest.permission.READ_PHONE_STATE,
            Manifest.permission.READ_CALL_LOG,
            Manifest.permission.READ_PHONE_NUMBERS,
            Manifest.permission.SEND_SMS,
            Manifest.permission.ANSWER_PHONE_CALLS
        )
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            perms.add(Manifest.permission.POST_NOTIFICATIONS)
        }
        val needed = perms.filter {
            ContextCompat.checkSelfPermission(act, it) != PackageManager.PERMISSION_GRANTED
        }
        if (needed.isEmpty()) {
            result.success(perms.associateWith { p ->
                ContextCompat.checkSelfPermission(act, p) == PackageManager.PERMISSION_GRANTED
            })
            return
        }
        Bridge.pendingPermResult = result
        Bridge.pendingPermPerms = perms
        ActivityCompat.requestPermissions(act, needed.toTypedArray(), Bridge.REQ_CALL_PERMS)
    }

    /** Requests READ_PHONE_NUMBERS + READ_CONTACTS (+ POST_NOTIFICATIONS) for the
     *  auto-answer contacts-only filter. Returns a map of permission -> granted. */
    private fun requestAutoAnswerPermissions(result: MethodChannel.Result) {
        val act = Bridge.activityRef
        if (act == null) {
            result.success(emptyMap<String, Boolean>())
            return
        }
        val perms = mutableListOf(
            Manifest.permission.READ_PHONE_NUMBERS,
            Manifest.permission.READ_CONTACTS
        )
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            perms.add(Manifest.permission.POST_NOTIFICATIONS)
        }
        val needed = perms.filter {
            ContextCompat.checkSelfPermission(act, it) != PackageManager.PERMISSION_GRANTED
        }
        if (needed.isEmpty()) {
            result.success(perms.associateWith { p ->
                ContextCompat.checkSelfPermission(act, p) == PackageManager.PERMISSION_GRANTED
            })
            return
        }
        Bridge.pendingAaResult = result
        Bridge.pendingAaPerms = perms
        ActivityCompat.requestPermissions(act, needed.toTypedArray(), Bridge.REQ_AA_PERMS)
    }

    /**
     * Runs the SAME answer-button matching logic used by AutoAnswerAccessibilityService
     * against a caller-supplied list of nodes. Used by the in-app self-test so the
     * matching can be validated without a real incoming call.
     */
    private fun simulateAutoAnswerMatch(nodes: List<Map<String, Any?>>): Map<String, Any?> {
        val answerKw = AutoAnswerAccessibilityService.Companion.ANSWER_KEYWORDS
        val declineKw = AutoAnswerAccessibilityService.Companion.DECLINE_KEYWORDS
        var hasAnswer = false
        var hasDecline = false
        var answerIndex = -1
        nodes.forEachIndexed { i, n ->
            val clickable = n["clickable"] as? Boolean ?: false
            if (!clickable) return@forEachIndexed
            val text = (n["text"] as? String).orEmpty()
            val cd = (n["contentDescription"] as? String).orEmpty()
            val resId = (n["viewIdResourceName"] as? String).orEmpty().lowercase()
            val label = (text + " " + cd).lowercase()
            val isAns = answerKw.any { label.contains(it) } ||
                resId.contains("answer") || resId.contains("accept") || resId.contains("incoming")
            val isDec = declineKw.any { label.contains(it) } ||
                resId.contains("decline") || resId.contains("reject") ||
                resId.contains("disconnect") || resId.contains("hangup") || resId.contains("hang_up")
            if (isAns) { hasAnswer = true; if (answerIndex == -1) answerIndex = i }
            if (isDec) hasDecline = true
        }
        val incoming = hasAnswer && hasDecline
        return mapOf(
            "isIncomingCallScreen" to incoming,
            "wouldAnswer" to (incoming && answerIndex >= 0),
            "answerIndex" to answerIndex
        )
    }

    /** Returns the current grant state for call-monitor permissions WITHOUT
     *  prompting the user (used by the Dashboard to show status). */
    private fun checkCallMonitorPermissions(): Map<String, Boolean> {
        val act = Bridge.activityRef ?: return emptyMap()
        val perms = listOf(
            Manifest.permission.READ_PHONE_STATE,
            Manifest.permission.READ_CALL_LOG,
            Manifest.permission.READ_PHONE_NUMBERS,
            Manifest.permission.SEND_SMS,
            Manifest.permission.ANSWER_PHONE_CALLS
        ) + if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            listOf(Manifest.permission.POST_NOTIFICATIONS)
        } else emptyList()
        return perms.associateWith { p ->
            ContextCompat.checkSelfPermission(act, p) == PackageManager.PERMISSION_GRANTED
        }
    }

    /** (Re)starts the native CallMonitorService so it re-registers its
     *  listeners/observers after permissions are granted. */
    private fun restartCallMonitor(result: MethodChannel.Result) {
        try {
            CallMonitorService.start(context)
            result.success(true)
        } catch (_: Exception) {
            result.success(false)
        }
    }

    /** Opens the app's system settings screen so the user can manually grant
     *  restricted permissions (e.g. READ_CALL_LOG on Android 11+). */
    private fun openCallMonitorSettings(result: MethodChannel.Result) {
        try {
            val intent = Intent(android.provider.Settings.ACTION_APPLICATION_DETAILS_SETTINGS).apply {
                data = android.net.Uri.parse("package:com.example.anime_waifu")
                addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
            }
            context.startActivity(intent)
            result.success(true)
        } catch (_: Exception) {
            result.success(false)
        }
    }

    /** True if the user has granted Notification Listener access (needed for the
     *  missed-call notification fallback). */
    private fun isNotificationListenerEnabled(): Boolean {
        return try {
            val enabled = android.provider.Settings.Secure.getString(
                context.contentResolver,
                "enabled_notification_listeners"
            )
            enabled != null && enabled.contains(context.packageName)
        } catch (_: Exception) {
            false
        }
    }

    /** Opens the system Notification Access settings screen. */
    private fun openNotificationListenerSettings(result: MethodChannel.Result) {
        try {
            val intent = Intent(android.provider.Settings.ACTION_NOTIFICATION_LISTENER_SETTINGS).apply {
                addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
            }
            context.startActivity(intent)
            result.success(true)
        } catch (_: Exception) {
            result.success(false)
        }
    }

    /** Opens the system Accessibility settings screen (needed to enable the
     *  auto-answer service). */
    private fun openAccessibilitySettings(result: MethodChannel.Result) {
        try {
            val intent = Intent(android.provider.Settings.ACTION_ACCESSIBILITY_SETTINGS).apply {
                addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
            }
            context.startActivity(intent)
            result.success(true)
        } catch (_: Exception) {
            result.success(false)
        }
    }

    private fun setFocusModeBlockedApps(call: MethodCall, result: MethodChannel.Result) {
        try {
            context.getSharedPreferences("focus_mode_prefs", Context.MODE_PRIVATE)
                .edit().putStringSet("blocked_apps", call.argument<List<String>>("apps")?.toSet() ?: emptySet()).apply()
            result.success(true)
        } catch (_: Exception) {
            result.success(false)
        }
    }

    private fun isAppBlockedByFocus(call: MethodCall, result: MethodChannel.Result) {
        try {
            val blocked = context.getSharedPreferences("focus_mode_prefs", Context.MODE_PRIVATE).getStringSet("blocked_apps", emptySet())
            result.success(blocked?.contains(call.argument<String>("packageName") ?: "") == true)
        } catch (_: Exception) {
            result.success(false)
        }
    }

    private fun getFocusModeBlockedApps(result: MethodChannel.Result) {
        try {
            result.success(context.getSharedPreferences("focus_mode_prefs", Context.MODE_PRIVATE).getStringSet("blocked_apps", emptySet())?.toList() ?: emptyList<String>())
        } catch (_: Exception) {
            result.success(emptyList<String>())
        }
    }

    private fun openHomeSettings(result: MethodChannel.Result) {
        try {
            context.startActivity(Intent(Settings.ACTION_MANAGE_DEFAULT_APPS_SETTINGS).apply {
                addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
            })
            result.success(true)
        } catch (_: Exception) {
            result.success(false)
        }
    }

    private fun hasUsageAccess(): Boolean {
        return try {
            val appOps = context.getSystemService(Context.APP_OPS_SERVICE) as AppOpsManager
            appOps.checkOpNoThrow("android:get_usage_stats", android.os.Process.myUid(), context.packageName) == AppOpsManager.MODE_ALLOWED
        } catch (_: Exception) {
            false
        }
    }

    private fun openUsageAccessSettings(result: MethodChannel.Result) {
        try {
            context.startActivity(Intent(Settings.ACTION_USAGE_ACCESS_SETTINGS).apply {
                addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
            })
            result.success(true)
        } catch (_: Exception) {
            result.success(false)
        }
    }

    private fun getUsageStats(result: MethodChannel.Result) {
        val emptyResult = mapOf<String, Any>(
            "hasPermission" to false,
            "todayMs" to 0L,
            "daily" to List(7) { 0L },
            "apps" to emptyList<Map<String, Any>>()
        )
        try {
            if (!hasUsageAccess()) {
                result.success(emptyResult)
                return
            }
            val usageStatsManager = context.getSystemService(Context.USAGE_STATS_SERVICE) as UsageStatsManager
            val pm = context.packageManager

            // Build 7-day daily totals
            val daily = mutableListOf<Long>()
            val now = System.currentTimeMillis()
            for (i in 6 downTo 0) {
                val cal = Calendar.getInstance().apply {
                    timeInMillis = now
                    add(Calendar.DAY_OF_YEAR, -i)
                    set(Calendar.HOUR_OF_DAY, 0)
                    set(Calendar.MINUTE, 0)
                    set(Calendar.SECOND, 0)
                    set(Calendar.MILLISECOND, 0)
                }
                val dayStart = cal.timeInMillis
                cal.add(Calendar.DAY_OF_YEAR, 1)
                val dayEnd = cal.timeInMillis
                val stats = usageStatsManager.queryUsageStats(UsageStatsManager.INTERVAL_DAILY, dayStart, dayEnd)
                val totalMs = stats.sumOf { it.totalTimeInForeground }
                daily.add(totalMs)
            }

            // Today's per-app breakdown
            val todayCal = Calendar.getInstance().apply {
                set(Calendar.HOUR_OF_DAY, 0)
                set(Calendar.MINUTE, 0)
                set(Calendar.SECOND, 0)
                set(Calendar.MILLISECOND, 0)
            }
            val todayStats = usageStatsManager.queryUsageStats(UsageStatsManager.INTERVAL_DAILY, todayCal.timeInMillis, now)
            // Aggregate by package name
            val appMap = mutableMapOf<String, Long>()
            for (s in todayStats) {
                if (s.totalTimeInForeground > 0) {
                    appMap[s.packageName] = (appMap[s.packageName] ?: 0L) + s.totalTimeInForeground
                }
            }
            val todayMs = daily.lastOrNull() ?: 0L
            val apps = appMap.filter { it.value > 60_000L }
                .entries.sortedByDescending { it.value }
                .map { entry ->
                    val appName = try {
                        val ai = pm.getApplicationInfo(entry.key, 0)
                        pm.getApplicationLabel(ai).toString()
                    } catch (_: Exception) {
                        entry.key
                    }
                    mapOf<String, Any>("name" to appName, "packageName" to entry.key, "ms" to entry.value)
                }

            result.success(mapOf<String, Any>(
                "hasPermission" to true,
                "todayMs" to todayMs,
                "daily" to daily,
                "apps" to apps
            ))
        } catch (_: Exception) {
            result.success(emptyResult)
        }
    }

    private fun getRecentApps(call: MethodCall, result: MethodChannel.Result) {
        try {
            if (!hasUsageAccess()) {
                result.success(emptyList<Map<String, Any>>())
                return
            }
            val limit = call.argument<Int>("limit") ?: 8
            val usageStatsManager = context.getSystemService(Context.USAGE_STATS_SERVICE) as UsageStatsManager
            val pm = context.packageManager
            val end = System.currentTimeMillis()
            val start = end - 24 * 60 * 60 * 1000
            val stats = usageStatsManager.queryUsageStats(UsageStatsManager.INTERVAL_DAILY, start, end)
            val launcherIntent = Intent(Intent.ACTION_MAIN).addCategory(Intent.CATEGORY_LAUNCHER)
            val launchable = pm.queryIntentActivities(launcherIntent, 0).map { it.activityInfo.packageName }.toSet()
            val recentApps = stats
                .filter { it.lastTimeUsed > 0 && launchable.contains(it.packageName) }
                .sortedByDescending { it.lastTimeUsed }
                .distinctBy { it.packageName }
                .take(limit)
                .map { stat ->
                    val appName = try {
                        val ai = pm.getApplicationInfo(stat.packageName, 0)
                        pm.getApplicationLabel(ai).toString()
                    } catch (_: Exception) {
                        stat.packageName
                    }
                    mapOf<String, Any>("name" to appName, "packageName" to stat.packageName, "lastUsed" to stat.lastTimeUsed)
                }
            result.success(recentApps)
        } catch (_: Exception) {
            result.success(emptyList<Map<String, Any>>())
        }
    }

    private fun getAppIcon(call: MethodCall, result: MethodChannel.Result) {
        val pkg = call.argument<String>("packageName") ?: ""
        if (pkg.isEmpty()) {
            result.success(null)
            return
        }
        try {
            val pm = context.packageManager
            val intent = pm.getLaunchIntentForPackage(pkg)
            val drawable: Drawable? = try {
                if (intent != null) {
                    val resolveInfo = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
                        pm.resolveActivity(intent, PackageManager.ResolveInfoFlags.of(0))
                    } else {
                        @Suppress("DEPRECATION")
                        pm.resolveActivity(intent, 0)
                    }
                    resolveInfo?.loadIcon(pm)
                } else null
            } catch (_: Exception) { null } ?: try {
                val appInfo = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
                    pm.getApplicationInfo(pkg, PackageManager.ApplicationInfoFlags.of(0))
                } else {
                    @Suppress("DEPRECATION")
                    pm.getApplicationInfo(pkg, 0)
                }
                appInfo.loadIcon(pm)
            } catch (_: Exception) {
                try {
                    pm.getApplicationIcon(pkg)
                } catch (_: Exception) {
                    null
                }
            }

            if (drawable == null) {
                result.success(null)
                return
            }

            result.success(drawableToPngBytes(drawable))
        } catch (e: Exception) {
            result.success(null)
        }
    }

    private fun drawableToPngBytes(drawable: Drawable?, sizePx: Int = 192): ByteArray? {
        if (drawable == null) return null
        return try {
            val bitmap = Bitmap.createBitmap(sizePx, sizePx, Bitmap.Config.ARGB_8888)
            val canvas = Canvas(bitmap)
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O && drawable is AdaptiveIconDrawable) {
                val viewport = 108
                val scale = sizePx.toFloat() / viewport.toFloat()
                canvas.save()
                canvas.scale(scale, scale)
                drawable.background?.setBounds(0, 0, viewport, viewport)
                drawable.foreground?.setBounds(0, 0, viewport, viewport)
                val maskPath = Path()
                maskPath.addRoundRect(
                    RectF(0f, 0f, viewport.toFloat(), viewport.toFloat()),
                    viewport * 0.27f,
                    viewport * 0.27f,
                    Path.Direction.CW
                )
                canvas.clipPath(maskPath)
                drawable.background?.draw(canvas)
                drawable.foreground?.draw(canvas)
                canvas.restore()
            } else {
                val paint = Paint(Paint.ANTI_ALIAS_FLAG or Paint.FILTER_BITMAP_FLAG)
                if (drawable is BitmapDrawable) {
                    val source = drawable.bitmap
                    val scale = minOf(
                        sizePx.toFloat() / source.width.toFloat(),
                        sizePx.toFloat() / source.height.toFloat()
                    )
                    val width = (source.width * scale).toInt().coerceAtLeast(1)
                    val height = (source.height * scale).toInt().coerceAtLeast(1)
                    val left = (sizePx - width) / 2
                    val top = (sizePx - height) / 2
                    canvas.drawBitmap(
                        source,
                        Rect(0, 0, source.width, source.height),
                        Rect(left, top, left + width, top + height),
                        paint
                    )
                } else {
                    drawable.setBounds(0, 0, sizePx, sizePx)
                    drawable.draw(canvas)
                }
            }
            val out = ByteArrayOutputStream()
            bitmap.compress(Bitmap.CompressFormat.PNG, 100, out)
            out.toByteArray()
        } catch (_: Exception) {
            null
        }
    }

    private fun getStepCount(result: MethodChannel.Result) {
        val manager = context.getSystemService(Context.SENSOR_SERVICE) as? SensorManager
        val sensor = manager?.getDefaultSensor(Sensor.TYPE_STEP_COUNTER)
        if (manager == null || sensor == null) {
            result.success(-1)
            return
        }

        val completed = java.util.concurrent.atomic.AtomicBoolean(false)
        val listener = object : SensorEventListener {
            override fun onSensorChanged(event: SensorEvent) {
                if (completed.compareAndSet(false, true)) {
                    manager.unregisterListener(this)
                    result.success(event.values.firstOrNull()?.toInt() ?: -1)
                }
            }

            override fun onAccuracyChanged(sensor: Sensor?, accuracy: Int) = Unit
        }

        val timeout = Runnable {
            if (completed.compareAndSet(false, true)) {
                manager.unregisterListener(listener)
                result.success(-1)
            }
        }
        if (!manager.registerListener(listener, sensor, SensorManager.SENSOR_DELAY_NORMAL)) {
            result.success(-1)
            return
        }
        Handler(Looper.getMainLooper()).postDelayed(timeout, 2000)
    }

    // ---- Phone Black Box: read the local telemetry ring-buffer ----

    private fun jsonToMap(j: JSONObject): Map<String, Any> {
        val map = mutableMapOf<String, Any>()
        val it = j.keys()
        while (it.hasNext()) {
            val k = it.next()
            map[k] = j.get(k)
        }
        return map
    }

    private fun readLastBlackBox(): Map<String, Any> {
        return try {
            val file = File(context.filesDir, "blackbox/blackbox.jsonl")
            if (!file.exists()) return emptyMap()
            val last = file.useLines { seq -> seq.lastOrNull { l -> l.isNotBlank() } }
            if (last.isNullOrBlank()) emptyMap() else jsonToMap(JSONObject(last))
        } catch (_: Exception) {
            emptyMap()
        }
    }

    private fun queryBlackBox(from: Long, to: Long, maxPoints: Int): List<Map<String, Any>> {
        return try {
            val file = File(context.filesDir, "blackbox/blackbox.jsonl")
            if (!file.exists()) return emptyList()
            val all = file.useLines { seq ->
                seq.mapNotNull { line ->
                    try {
                        val j = JSONObject(line)
                        val t = j.optLong("t", 0L)
                        if (t in from..to) j else null
                    } catch (_: Exception) {
                        null
                    }
                }.toList()
            }
            val chosen = if (all.size > maxPoints) {
                val step = (all.size.toDouble() / maxPoints).toInt().coerceAtLeast(1)
                val list = mutableListOf<JSONObject>()
                var i = 0
                while (i < all.size) {
                    list.add(all[i])
                    i += step
                }
                if (list.last() != all.last()) list.add(all.last())
                list
            } else {
                all
            }
            chosen.map { jsonToMap(it) }
        } catch (_: Exception) {
            emptyList()
        }
    }

    private fun clearBlackBox() {
        try {
            File(context.filesDir, "blackbox/blackbox.jsonl").delete()
        } catch (_: Exception) {
        }
    }
}
