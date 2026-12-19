package com.example.anime_waifu

import android.Manifest
import android.app.AlarmManager
import android.app.WallpaperManager
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.graphics.BitmapFactory
import android.graphics.Color
import android.hardware.camera2.CameraCharacteristics
import android.hardware.camera2.CameraManager
import android.media.AudioManager
import android.media.session.MediaController
import android.media.session.MediaSessionManager
import android.media.AudioAttributes
import android.net.ConnectivityManager
import android.net.NetworkCapabilities
import android.net.Uri
import android.os.BatteryManager
import android.os.Build
import android.os.Bundle
import android.os.PowerManager
import android.provider.AlarmClock
import android.provider.Settings
import android.view.KeyEvent
import android.view.View
import android.view.WindowManager
import androidx.core.app.ActivityCompat
import androidx.core.app.NotificationCompat
import androidx.core.content.ContextCompat
import androidx.core.view.ViewCompat
import androidx.core.view.WindowCompat
import androidx.core.view.WindowInsetsCompat
import androidx.core.view.WindowInsetsControllerCompat
import io.flutter.embedding.android.FlutterFragmentActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import com.ryanheise.audioservice.AudioServiceFragmentActivity

class MainActivity : AudioServiceFragmentActivity() {
    private lateinit var onnxHelper: OnnxInferenceHelper
    private var paymentHandoffPending = false
    private val channelName = "anime_waifu/assistant_mode"
    private val assistantChannelId = "assistant_mode_channel_silent_v3"
    private val assistantStatusChannelId = "assistant_status_channel_v2"
    private val wakeEventChannelId = "assistant_wake_event_channel_alert_v4"
    private val wakeVibrateChannelId = "assistant_wake_event_channel_vibrate_v1"
    private val assistantNotificationId = 2002
    private val wakeEventNotificationId = 2003

    private var lastImeVisible: Boolean? = null

    companion object {
        private const val DARK_SYSTEM_BAR_COLOR = 0xFF0B0B12.toInt()
    }

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        applyImmersiveDarkSystemBars()
        findViewById<View>(android.R.id.content)?.let { content ->
            ViewCompat.setOnApplyWindowInsetsListener(content) { view, insets ->
                enforceDarkSystemBarAppearance()
                val imeVisible = insets.isVisible(WindowInsetsCompat.Type.ime())
                if (lastImeVisible != imeVisible) {
                    lastImeVisible = imeVisible
                    view.post { syncSystemBarsForIme(imeVisible) }
                }
                ViewCompat.onApplyWindowInsets(view, insets)
            }
        }
    }

    override fun onWindowFocusChanged(hasFocus: Boolean) {
        super.onWindowFocusChanged(hasFocus)
        if (hasFocus) {
            applyImmersiveDarkSystemBars()
        }
    }

    private fun enforceDarkSystemBarAppearance() {
        val win = window ?: return
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            if (win.isStatusBarContrastEnforced) {
                win.isStatusBarContrastEnforced = false
            }
            if (win.isNavigationBarContrastEnforced) {
                win.isNavigationBarContrastEnforced = false
            }
        }
        if (Build.VERSION.SDK_INT < 35) {
            @Suppress("DEPRECATION")
            run {
                if (win.statusBarColor != DARK_SYSTEM_BAR_COLOR) {
                    win.statusBarColor = DARK_SYSTEM_BAR_COLOR
                }
                if (win.navigationBarColor != DARK_SYSTEM_BAR_COLOR) {
                    win.navigationBarColor = DARK_SYSTEM_BAR_COLOR
                }
            }
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) {
                @Suppress("DEPRECATION")
                if (win.navigationBarDividerColor != Color.TRANSPARENT) {
                    win.navigationBarDividerColor = Color.TRANSPARENT
                }
            }
        }
        val controller = WindowInsetsControllerCompat(win, win.decorView)
        if (controller.isAppearanceLightStatusBars) {
            controller.isAppearanceLightStatusBars = false
        }
        if (controller.isAppearanceLightNavigationBars) {
            controller.isAppearanceLightNavigationBars = false
        }
    }

    private fun syncSystemBarsForIme(imeVisible: Boolean) {
        val win = window ?: return
        WindowCompat.setDecorFitsSystemWindows(win, false)
        enforceDarkSystemBarAppearance()
        val controller = WindowInsetsControllerCompat(win, win.decorView)
        controller.systemBarsBehavior =
            WindowInsetsControllerCompat.BEHAVIOR_SHOW_TRANSIENT_BARS_BY_SWIPE
        if (imeVisible) {
            // Keep the status bar cleanly visible in dark edge-to-edge mode while
            // typing so SystemUI does not show a blank light strip above the app.
            controller.show(WindowInsetsCompat.Type.statusBars())
            controller.hide(WindowInsetsCompat.Type.navigationBars())
        } else {
            controller.hide(WindowInsetsCompat.Type.systemBars())
        }
    }

    private fun applyImmersiveDarkSystemBars() {
        val win = window ?: return
        WindowCompat.setDecorFitsSystemWindows(win, false)

        val targetCutoutMode = when {
            Build.VERSION.SDK_INT >= Build.VERSION_CODES.R ->
                WindowManager.LayoutParams.LAYOUT_IN_DISPLAY_CUTOUT_MODE_ALWAYS
            Build.VERSION.SDK_INT >= Build.VERSION_CODES.P ->
                WindowManager.LayoutParams.LAYOUT_IN_DISPLAY_CUTOUT_MODE_SHORT_EDGES
            else -> null
        }
        if (targetCutoutMode != null && Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) {
            val attrs = win.attributes
            if (attrs.layoutInDisplayCutoutMode != targetCutoutMode) {
                attrs.layoutInDisplayCutoutMode = targetCutoutMode
                win.attributes = attrs
            }
        }

        val imeVisible = ViewCompat.getRootWindowInsets(win.decorView)
            ?.isVisible(WindowInsetsCompat.Type.ime()) == true
        lastImeVisible = imeVisible
        syncSystemBarsForIme(imeVisible)
    }

    private fun getCurrentWaifuName(): String {
        return NativeWaifuProfiles.current(this).name
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        // Register O2 Launcher Bridge for device control
        Bridge.register(flutterEngine, applicationContext, this)

        // Forward missed call events from native CallMonitorService to Flutter
        CallMonitorBridge.onMissedCall = { number, durationMs ->
            Bridge.sendMissedCallEvent(number, durationMs)
        }

        // Register assistant-mode / wake-word / overlay / PiP channels at
        // engine SETUP time. (See registerAssistantChannels docs — this whole
        // block used to be misplaced in cleanUpFlutterEngine, the teardown hook.)
        registerAssistantChannels(flutterEngine)
        registerLiveWallpaperChannel(flutterEngine)
        registerAppLockChannel(flutterEngine)
        // Presence channels (battery / media_info / motion / usage_stats).
        // These were implemented but never registered, so every Dart call
        // threw MissingPluginException.
        registerPresenceChannels(flutterEngine)

        // Sync active launcher icon with saved waifu profile on startup
        try {
            val currentWaifu = NativeWaifuProfiles.current(this).id
            val savedIcon = getSharedPreferences("launcher_icon", Context.MODE_PRIVATE)
                .getString("active_waifu", currentWaifu) ?: currentWaifu
            val target = if (savedIcon != "zero_two" && savedIcon.isNotEmpty()) savedIcon else currentWaifu
            val active = getActiveLauncherIcon()
            if (active != target) {
                switchLauncherIcon(target)
            }
        } catch (_: Exception) {}
    }

    override fun cleanUpFlutterEngine(flutterEngine: FlutterEngine) {
        super.cleanUpFlutterEngine(flutterEngine)
        // Clear the callback so the native service falls back to default SMS
        // when Flutter is not available.
        CallMonitorBridge.onMissedCall = null
    }

    override fun onResume() {
        super.onResume()
        applyImmersiveDarkSystemBars()
        if (paymentHandoffPending) {
            paymentHandoffPending = false
            AssistantOverlayController.endPaymentProtection(
                "upi_flutter",
                applicationContext
            )
        }
        // (Re)start the call monitor whenever the app returns to the foreground
        // (e.g. after the user granted READ_CALL_LOG in Settings) so it
        // re-registers its listeners/observers with the new permissions.
        try {
            if (CallMonitorService.isEnabled(this)) {
                CallMonitorService.start(this)
            }
        } catch (_: Exception) {}
    }

    override fun onPause() {
        if (isAppLockEnabled()) {
            window.addFlags(WindowManager.LayoutParams.FLAG_SECURE)
        }
        super.onPause()
    }

    private fun isAppLockEnabled(): Boolean {
        return getSharedPreferences("FlutterSharedPreferences", Context.MODE_PRIVATE)
            .getBoolean("flutter.app_lock_enabled", false)
    }

    override fun onRequestPermissionsResult(
        requestCode: Int,
        permissions: Array<out String>,
        grantResults: IntArray
    ) {
        super.onRequestPermissionsResult(requestCode, permissions, grantResults)
        Bridge.onRequestPermissionsResult(requestCode, grantResults)
        // If call-monitor permissions were just granted, (re)start the native
        // CallMonitorService so it re-registers the telephony listener now that
        // the required permissions are present.
        if (requestCode == Bridge.REQ_CALL_PERMS) {
            try {
                CallMonitorService.start(this)
            } catch (_: Exception) {}
        }
    }

    /**
     * Registers all assistant-mode / wake-word / overlay / PiP channels and
     * starts the native support services. MUST run at engine SETUP.
     *
     * BUG HISTORY: this entire block previously lived inside
     * cleanUpFlutterEngine() — Flutter's engine *teardown* hook — so it never
     * ran during normal operation. Result: the `anime_waifu/assistant_mode`
     * MethodChannel had no handler (foreground service never started → no
     * background execution) and the wake-audio EventChannel had no handler
     * (wake word received no microphone audio → never triggered). Moving it
     * here fixes both at once.
     */
    private fun registerAssistantChannels(flutterEngine: FlutterEngine) {
        // Start the native call monitor service
        CallMonitorService.start(this)

        // Register wake-word audio capture EventChannel
        io.flutter.plugin.common.EventChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            WakeAudioCapture.CHANNEL_NAME
        ).setStreamHandler(WakeAudioCapture(applicationContext))

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, channelName)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "beginPaymentHandoff" -> {
                        paymentHandoffPending = true
                        AssistantOverlayController.beginPaymentProtection("upi_flutter")
                        result.success(true)
                    }
                    "endPaymentHandoff" -> {
                        paymentHandoffPending = false
                        AssistantOverlayController.endPaymentProtection(
                            "upi_flutter",
                            applicationContext
                        )
                        result.success(true)
                    }
                    "start" -> {
                        val apiKey = call.argument<String>("apiKey")
                        val apiUrl = call.argument<String>("apiUrl")
                        val model = call.argument<String>("model")
                        val systemPrompt = call.argument<String>("systemPrompt")
                        val ttsApiKey = call.argument<String>("ttsApiKey")
                        val ttsModel = call.argument<String>("ttsModel")
                        val ttsVoice = call.argument<String>("ttsVoice")
                        val ttsSpeed = call.argument<Double>("ttsSpeed")
                        val requireMicrophone = call.argument<Boolean>("requireMicrophone")
                        val intervalMs = when (val arg = call.argument<Any>("intervalMs")) {
                            is Number -> arg.toLong()
                            else -> 15000L
                        }
                        val proactiveRandomEnabled = call.argument<Boolean>("proactiveRandomEnabled")
                        startAssistantService(
                            apiKey,
                            apiUrl,
                            model,
                            systemPrompt,
                            ttsApiKey,
                            ttsModel,
                            ttsVoice,
                            ttsSpeed,
                            requireMicrophone,
                            intervalMs,
                            proactiveRandomEnabled
                        )
                        result.success(true)
                    }
                    "stop" -> {
                        stopAssistantService()
                        result.success(true)
                    }
                    "isRunning" -> {
                        result.success(AssistantForegroundService.isRunning)
                    }
                    "bringToFront" -> {
                        bringAppToFront()
                        result.success(true)
                    }
                    "canDrawOverlays" -> {
                        result.success(canDrawOverlays())
                    }
                    "requestOverlayPermission" -> {
                        requestOverlayPermission()
                        result.success(true)
                    }
                    "showOverlay" -> {
                        val status = call.argument<String>("status") ?: "Listening..."
                        val transcript = call.argument<String>("transcript") ?: ""
                        showOverlay(status, transcript)
                        result.success(true)
                    }
                    "updateOverlay" -> {
                        val status = call.argument<String>("status") ?: "Listening..."
                        val transcript = call.argument<String>("transcript") ?: ""
                        updateOverlay(status, transcript)
                        result.success(true)
                    }
                    "hideOverlay" -> {
                        hideOverlay()
                        result.success(true)
                    }
                    "canPostNotifications" -> {
                        result.success(canPostNotifications())
                    }
                    "requestNotificationPermission" -> {
                        requestNotificationPermission()
                        result.success(true)
                    }
                    "openNotificationSettings" -> {
                        openNotificationSettings()
                        result.success(true)
                    }
                    "isIgnoringBatteryOptimizations" -> {
                        result.success(isIgnoringBatteryOptimizations())
                    }
                    "requestIgnoreBatteryOptimizations" -> {
                        requestIgnoreBatteryOptimizations()
                        result.success(true)
                    }
                    "showListeningNotification" -> {
                        val status = call.argument<String>("status") ?: "Listening..."
                        val transcript = call.argument<String>("transcript") ?: ""
                        val pulse = call.argument<Boolean>("pulse") ?: false
                        showListeningNotification(status, transcript, pulse)
                        result.success(true)
                    }
                    "setAssistantIdleNotification" -> {
                        setAssistantIdleNotification()
                        result.success(true)
                    }
                    "setProactiveMode" -> {
                        val enabled = call.argument<Boolean>("enabled") ?: false
                        setProactiveMode(enabled)
                        result.success(true)
                    }
                    "setWakeMode" -> {
                        val enabled = call.argument<Boolean>("enabled") ?: false
                        setWakeMode(enabled)
                        result.success(true)
                    }
                    "openAppByPackage" -> {
                        val packageName = call.argument<String>("package") ?: ""
                        result.success(openAppByPackage(packageName))
                    }
                    "openResolvedIntent" -> {
                        val action = call.argument<String>("action") ?: ""
                        val category = call.argument<String>("category")
                        val data = call.argument<String>("data")
                        result.success(openResolvedIntent(action, category, data))
                    }
                    "openAppByName" -> {
                        val query = call.argument<String>("query") ?: ""
                        result.success(openAppByName(query))
                    }
                    "setLauncherIconVariant" -> {
                        val variant = call.argument<String>("variant") ?: "old"
                        result.success(setLauncherIconVariant(variant))
                    }
                    "getLauncherIconVariant" -> {
                        result.success(getLauncherIconVariant())
                    }
                    "switchLauncherIcon" -> {
                        val waifuId = call.argument<String>("waifuId") ?: "zero_two"
                        result.success(switchLauncherIcon(waifuId))
                    }
                    "getActiveLauncherIcon" -> {
                        result.success(getActiveLauncherIcon())
                    }
                    "setLauncherAppName" -> {
                        val name = call.argument<String>("name") ?: ""
                        result.success(setLauncherAppName(name))
                    }
                    "setAlarm" -> {
                        val hour = call.argument<Int>("hour") ?: -1
                        val minute = call.argument<Int>("minute") ?: 0
                        val message = call.argument<String>("message") ?: "${getCurrentWaifuName()} Alarm"
                        result.success(setAlarm(hour, minute, message))
                    }
                    "shareText" -> {
                        val text = call.argument<String>("text") ?: ""
                        shareText(text)
                        result.success(true)
                    }
                    "makePhoneCall" -> {
                        val number = call.argument<String>("number") ?: ""
                        result.success(makePhoneCall(number))
                    }
                    "toggleFlashlight" -> {
                        val on = call.argument<Boolean>("on") ?: false
                        result.success(toggleFlashlight(on))
                    }
                    "getBatteryLevel" -> {
                        result.success(getBatteryLevel())
                    }
                    "setTimer" -> {
                        val seconds = call.argument<Int>("seconds") ?: -1
                        val message = call.argument<String>("message") ?: "${getCurrentWaifuName()} Timer"
                        result.success(setTimer(seconds, message))
                    }
                    "setVolume" -> {
                        val level = call.argument<Int>("level") ?: -1
                        setVolume(level)
                        result.success(true)
                    }
                    "isWifiConnected" -> {
                        result.success(isWifiConnected())
                    }
                    "mediaControl" -> {
                        val action = call.argument<String>("action") ?: "play"
                        sendMediaKey(action)
                        result.success(true)
                    }

                     "scheduleReminder" -> {
                        val id = call.argument<String>("id") ?: ""
                        val text = call.argument<String>("text") ?: ""
                        val delayMs = call.argument<Int>("delayMs") ?: 0
                        scheduleReminderNotification(id, text, delayMs.toLong())
                        result.success(true)
                    }
                    "addCalendarEvent" -> {
                        val title = call.argument<String>("title") ?: ""
                        val date = call.argument<String>("date") ?: ""
                        val time = call.argument<String>("time") ?: ""
                        result.success(addCalendarEvent(title, date, time))
                    }
                    "getClipboard" -> {
                        result.success(getClipboardText())
                    }
                    "getRecentNotifications" -> {
                        result.success(getRecentNotifications())
                    }
                    "getPendingTransactions" -> {
                        result.success(getPendingTransactions())
                    }
                    "clearPendingTransactions" -> {
                        clearPendingTransactions()
                        result.success(true)
                    }
                    "getLastSms" -> {
                        val contact = call.argument<String>("contact")
                        result.success(getLastSms(contact))
                    }
                    "getRecentSms" -> {
                        val limit = call.argument<Int>("limit") ?: 50
                        result.success(getRecentSms(limit))
                    }
                    "lookupContact" -> {
                        val name = call.argument<String>("name") ?: ""
                        result.success(lookupContact(name))
                    }
                    "showAssistantOverlay" -> {
                        result.success(showAssistantOverlay())
                    }
                    "getForegroundApp" -> {
                        val pkg = getForegroundApp()
                        result.success(pkg)
                    }
                    "getNowPlaying" -> {
                        val info = getNowPlayingInfo()
                        result.success(info)
                    }
                    "isCharging" -> {
                        result.success(isCharging())
                    }
                    // Advanced Notification Features
                    "showProgressNotification" -> {
                        val title = call.argument<String>("title") ?: "Loading..."
                        val progress = call.argument<Int>("progress") ?: 0
                        val notifId = call.argument<Int>("notifId") ?: 3001
                        val channelId = call.argument<String>("channelId") ?: assistantStatusChannelId
                        showProgressNotification(title, progress, notifId, channelId)
                        result.success(true)
                    }
                    "showInteractiveNotification" -> {
                        val title = call.argument<String>("title") ?: "Title"
                        val message = call.argument<String>("message") ?: "Message"
                        val notifId = call.argument<Int>("notifId") ?: 3002
                        val channelId = call.argument<String>("channelId") ?: wakeEventChannelId
                        val actions = call.argument<List<String>>("actions") ?: emptyList()
                        showInteractiveNotification(title, message, notifId, channelId, actions)
                        result.success(true)
                    }
                    "showGroupedNotification" -> {
                        val title = call.argument<String>("title") ?: "Title"
                        val message = call.argument<String>("message") ?: "Message"
                        val groupKey = call.argument<String>("groupKey") ?: "default_group"
                        val notifId = call.argument<Int>("notifId") ?: 3003
                        val channelId = call.argument<String>("channelId") ?: assistantStatusChannelId
                        showGroupedNotification(title, message, groupKey, notifId, channelId)
                        result.success(true)
                    }
                    "showInboxNotification" -> {
                        val title = call.argument<String>("title") ?: "Messages"
                        val messages = call.argument<List<String>>("messages") ?: emptyList()
                        val notifId = call.argument<Int>("notifId") ?: 3004
                        val channelId = call.argument<String>("channelId") ?: wakeEventChannelId
                        showInboxNotification(title, messages, notifId, channelId)
                        result.success(true)
                    }
                    "showHeadsUpNotification" -> {
                        val title = call.argument<String>("title") ?: "Alert!"
                        val message = call.argument<String>("message") ?: "Important notification"
                        val notifId = call.argument<Int>("notifId") ?: 3005
                        val channelId = call.argument<String>("channelId") ?: wakeEventChannelId
                        showHeadsUpNotification(title, message, notifId, channelId)
                        result.success(true)
                    }
                    "showMessageNotification" -> {
                        val sender = call.argument<String>("sender") ?: getCurrentWaifuName()
                        val message = call.argument<String>("message") ?: "Message"
                        val timestamp = call.argument<String>("timestamp") ?: "Now"
                        val notifId = call.argument<Int>("notifId") ?: 3006
                        val channelId = call.argument<String>("channelId") ?: wakeEventChannelId
                        showMessageNotification(sender, message, timestamp, notifId, channelId)
                        result.success(true)
                    }
                    "showBigTextNotification" -> {
                        val title = call.argument<String>("title") ?: "Title"
                        val bigText = call.argument<String>("bigText") ?: "Big notification text"
                        val notifId = call.argument<Int>("notifId") ?: 3007
                        val channelId = call.argument<String>("channelId") ?: assistantStatusChannelId
                        showBigTextNotification(title, bigText, notifId, channelId)
                        result.success(true)
                    }
                    "updateNotificationProgress" -> {
                        val notifId = call.argument<Int>("notifId") ?: 3001
                        val progress = call.argument<Int>("progress") ?: 0
                        updateProgressNotification(notifId, progress)
                        result.success(true)
                    }
                    "dismissNotification" -> {
                        val notifId = call.argument<Int>("notifId") ?: -1
                        if (notifId >= 0) {
                            val manager = getSystemService(NotificationManager::class.java)
                            manager?.cancel(notifId)
                            result.success(true)
                        } else {
                            result.success(false)
                        }
                    }
                    "clearAllNotifications" -> {
                        val manager = getSystemService(NotificationManager::class.java)
                        manager?.cancelAll()
                        result.success(true)
                    }
                    "suppressMicSound" -> {
                        // Briefly mutes STREAM_SYSTEM so the Android "mic-on"
                        // click/beep is inaudible. Restores after 500 ms.
                        try {
                            val am = getSystemService(Context.AUDIO_SERVICE) as AudioManager
                            val prev = am.getStreamVolume(AudioManager.STREAM_SYSTEM)
                            am.setStreamVolume(AudioManager.STREAM_SYSTEM, 0, 0)
                            android.os.Handler(android.os.Looper.getMainLooper())
                                .postDelayed({ am.setStreamVolume(AudioManager.STREAM_SYSTEM, prev, 0) }, 500)
                            result.success(true)
                        } catch (_: Exception) {
                            result.success(false)
                        }
                    }
                    else -> result.notImplemented()

                }
            }

        // PiP MethodChannel for anime player
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "com.animewaifu/pip")
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "enterPip" -> result.success(enterPipMode())
                    else -> result.notImplemented()
                }
            }

        // ONNX Emotion/Voice channel
        onnxHelper = OnnxInferenceHelper(this)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "com.example.anime_waifu/onnx")
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "initOnnx" -> {
                        val envReady = onnxHelper.initialize()
                        if (envReady) {
                            val whisperOk = onnxHelper.loadWhisperModel()
                            val sentimentOk = onnxHelper.loadSentimentModel()
                            result.success(whisperOk && sentimentOk)
                        } else {
                            result.success(false)
                        }
                    }
                    "analyzeVoice" -> {
                        // Quick demo block here returning simulated data since we don't have
                        // active AudioRecord streams hooked up specifically to this channel yet
                        // In production, this would record 3-5 seconds of 16kHz audio
                        // pass it into OnnxInferenceHelper.runWhisperInference(),
                        // and pass that output into runSentimentInference()
                        
                        val text = "I love this anime waifu application!"
                        val sentiment = onnxHelper.detectSentiment(text)
                        if (sentiment != null) {
                            val map = mapOf(
                                "text" to text,
                                "sentiment" to sentiment.first,
                                "confidence" to sentiment.second.toDouble()
                            )
                            result.success(map)
                        } else {
                            result.error("ONNX_ERROR", "Failed to run sentiment model", null)
                        }
                    }
                    else -> result.notImplemented()
                }
            }
    }

    /**
     * Registers the com.animewaifu. MethodChannels that RealWorldPresenceEngine
     * and ContextAwarenessService call from Dart. Without these handlers,
     * every invokeMethod call throws MissingPluginException.
     *
     * The implementation methods (getForegroundApp, getNowPlayingInfo,
     * isCharging, getBatteryLevel) already exist in this class — they were
     * previously only reachable via the anime_waifu/assistant_mode channel.
     */
    private fun registerPresenceChannels(flutterEngine: FlutterEngine) {
        val messenger = flutterEngine.dartExecutor.binaryMessenger

        // com.animewaifu/usage_stats → getForegroundApp
        MethodChannel(messenger, "com.animewaifu/usage_stats")
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "getForegroundApp" -> {
                        val pkg = getForegroundApp()
                        if (pkg != null) {
                            val appName = try {
                                val ai = packageManager.getApplicationInfo(pkg, 0)
                                packageManager.getApplicationLabel(ai).toString()
                            } catch (_: Exception) {
                                pkg
                            }
                            result.success(mapOf("package" to pkg, "appName" to appName))
                        } else {
                            result.success(mapOf("package" to "", "appName" to ""))
                        }
                    }
                    else -> result.notImplemented()
                }
            }

        // com.animewaifu/media_info → getNowPlaying
        MethodChannel(messenger, "com.animewaifu/media_info")
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "getNowPlaying" -> {
                        val info = getNowPlayingInfo()
                        if (info != null) {
                            val parts = info.split(",")
                            val title = parts.firstOrNull() ?: ""
                            val artist = if (parts.size > 1) parts[1] else ""
                            result.success(mapOf("title" to title, "artist" to artist))
                        } else {
                            result.success(mapOf("title" to "", "artist" to ""))
                        }
                    }
                    else -> result.notImplemented()
                }
            }

        // com.animewaifu/motion → getActivityState
        MethodChannel(messenger, "com.animewaifu/motion")
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "getActivityState" -> result.success("STATIONARY")
                    else -> result.notImplemented()
                }
            }

        // com.animewaifu/battery → getBatteryLevel, isCharging
        MethodChannel(messenger, "com.animewaifu/battery")
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "getBatteryLevel" -> result.success(getBatteryLevel())
                    "isCharging" -> result.success(isCharging())
                    else -> result.notImplemented()
                }
            }
    }

    /** FEAT-OS-002: com.animewaifu/live_wallpaper channel. */
    private fun registerLiveWallpaperChannel(flutterEngine: FlutterEngine) {
        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            "com.animewaifu/live_wallpaper"
        ).setMethodCallHandler { call, result ->
            when (call.method) {
                "setWallpaperToWaifu" -> result.success(setWallpaperToWaifu())
                "isWallpaperSupported" -> result.success(isLiveWallpaperSupported())
                else -> result.notImplemented()
            }
        }
    }

    private fun registerAppLockChannel(flutterEngine: FlutterEngine) {
        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            "com.animewaifu/app_lock"
        ).setMethodCallHandler { call, result ->
            when (call.method) {
                "setPrivacyBlur" -> {
                    val enabled = call.argument<Boolean>("enabled") ?: false
                    if (enabled) {
                        window.addFlags(WindowManager.LayoutParams.FLAG_SECURE)
                    } else {
                        window.clearFlags(WindowManager.LayoutParams.FLAG_SECURE)
                    }
                    result.success(true)
                }
                else -> result.notImplemented()
            }
        }
    }

    private fun isLiveWallpaperSupported(): Boolean {
        return try {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                packageManager.hasSystemFeature(PackageManager.FEATURE_LIVE_WALLPAPER)
            } else {
                WallpaperManager.getInstance(this) != null
            }
        } catch (_: Exception) {
            false
        }
    }

    private fun setWallpaperToWaifu(): Boolean {
        return try {
            val intent = Intent(WallpaperManager.ACTION_CHANGE_LIVE_WALLPAPER).apply {
                putExtra(
                    WallpaperManager.EXTRA_LIVE_WALLPAPER_COMPONENT,
                    ComponentName(this@MainActivity, WaifuWallpaperService::class.java)
                )
            }
            startActivity(intent)
            true
        } catch (_: Exception) {
            false
        }
    }

    private fun enterPipMode(): Boolean {
        return try {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                val params = android.app.PictureInPictureParams.Builder()
                    .setAspectRatio(android.util.Rational(16, 9))
                    .build()
                enterPictureInPictureMode(params)
                true
            } else {
                false
            }
        } catch (_: Exception) {
            false
        }
    }

    private val waifuAliases = mapOf(
        "zero_two" to "com.example.anime_waifu.IconZeroTwo",
        "rem" to "com.example.anime_waifu.IconRem",
        "celty" to "com.example.anime_waifu.IconCelty",
        "mikasa" to "com.example.anime_waifu.IconMikasa"
    )

    // Legacy methods for backward compatibility (AppIconPickerPage)
    private fun setLauncherIconVariant(variant: String): Boolean {
        return switchLauncherIcon(if (variant == "new") "rem" else "zero_two")
    }

    private fun getLauncherIconVariant(): String {
        return getActiveLauncherIcon()
    }

    private fun switchLauncherIcon(waifuId: String): Boolean {
        return try {
            val pm = packageManager
            // Disable ALL aliases first
            for ((_, aliasName) in waifuAliases) {
                pm.setComponentEnabledSetting(
                    ComponentName(this, aliasName),
                    PackageManager.COMPONENT_ENABLED_STATE_DISABLED,
                    PackageManager.DONT_KILL_APP
                )
            }
            // Enable the requested waifu alias
            val aliasName = waifuAliases[waifuId]
            if (aliasName != null) {
                pm.setComponentEnabledSetting(
                    ComponentName(this, aliasName),
                    PackageManager.COMPONENT_ENABLED_STATE_ENABLED,
                    PackageManager.DONT_KILL_APP
                )
                // Save active icon
                getSharedPreferences("launcher_icon", MODE_PRIVATE)
                    .edit().putString("active_waifu", waifuId).apply()
                true
            } else {
                false
            }
        } catch (_: Exception) {
            false
        }
    }

    private fun getActiveLauncherIcon(): String {
        return try {
            val saved = getSharedPreferences("launcher_icon", MODE_PRIVATE)
                .getString("active_waifu", "zero_two") ?: "zero_two"
            // Verify which alias is actually enabled
            for ((id, aliasName) in waifuAliases) {
                val state = packageManager.getComponentEnabledSetting(ComponentName(this, aliasName))
                if (state == PackageManager.COMPONENT_ENABLED_STATE_ENABLED) return id
            }
            saved
        } catch (_: Exception) {
            "zero_two"
        }
    }

    private fun setLauncherAppName(name: String): Boolean {
        // Launcher labels come from the enabled activity-alias manifest entry.
        // Android does not expose a supported API for mutating an installed
        // package's application label at runtime, so select the matching
        // built-in alias instead of mutating the transient ApplicationInfo.
        val waifuId = when (name.trim().lowercase()) {
            "zero two" -> "zero_two"
            "rem" -> "rem"
            "celty", "celty sturluson" -> "celty"
            "mikasa", "mikasa ackerman" -> "mikasa"
            else -> return false
        }
        return switchLauncherIcon(waifuId)
    }

    private fun componentEnabled(
        pm: PackageManager,
        component: ComponentName,
        defaultEnabled: Boolean
    ): Boolean {
        return when (pm.getComponentEnabledSetting(component)) {
            PackageManager.COMPONENT_ENABLED_STATE_ENABLED -> true
            PackageManager.COMPONENT_ENABLED_STATE_DISABLED,
            PackageManager.COMPONENT_ENABLED_STATE_DISABLED_USER,
            PackageManager.COMPONENT_ENABLED_STATE_DISABLED_UNTIL_USED -> false
            PackageManager.COMPONENT_ENABLED_STATE_DEFAULT -> defaultEnabled
            else -> defaultEnabled
        }
    }

    private fun startAssistantService(
        apiKey: String?,
        apiUrl: String?,
        model: String?,
        systemPrompt: String?,
        ttsApiKey: String?,
        ttsModel: String?,
        ttsVoice: String?,
        ttsSpeed: Double?,
        requireMicrophone: Boolean?,
        intervalMs: Long?,
        proactiveRandomEnabled: Boolean?
    ) {
        val intent = Intent(this, AssistantForegroundService::class.java).apply {
            putExtra("API_KEY", apiKey)
            putExtra("API_URL", apiUrl)
            putExtra("MODEL", model)
            putExtra("SYSTEM_PROMPT", systemPrompt)
            putExtra("TTS_API_KEY", ttsApiKey)
            putExtra("TTS_MODEL", ttsModel)
            putExtra("TTS_VOICE", ttsVoice)
            if (ttsSpeed != null) putExtra("TTS_SPEED", ttsSpeed)
            if (requireMicrophone != null) putExtra("REQUIRE_MICROPHONE", requireMicrophone)
            if (intervalMs != null) putExtra("INTERVAL_MS", intervalMs)
            if (proactiveRandomEnabled != null) {
                putExtra("PROACTIVE_RANDOM_ENABLED", proactiveRandomEnabled)
            }
        }
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            startForegroundService(intent)
        } else {
            startService(intent)
        }
    }

    private fun stopAssistantService() {
        val intent = Intent(this, AssistantForegroundService::class.java)
        stopService(intent)
    }

    private fun bringAppToFront() {
        val launchIntent = packageManager.getLaunchIntentForPackage(packageName)
        launchIntent?.addFlags(
            Intent.FLAG_ACTIVITY_NEW_TASK or
                Intent.FLAG_ACTIVITY_SINGLE_TOP or
                Intent.FLAG_ACTIVITY_CLEAR_TOP
        )
        if (launchIntent != null) {
            startActivity(launchIntent)
        }
    }

    private fun openAppByPackage(targetPackage: String): Boolean {
        return AppLaunchResolver.openByPackage(this, targetPackage)
    }

    private fun openResolvedIntent(
        action: String,
        category: String?,
        data: String?
    ): Boolean {
        return AppLaunchResolver.openResolvedIntent(this, action, category, data)
    }

    private fun openAppByName(query: String): String? {
        return AppLaunchResolver.openByName(this, query)
    }

    private fun canPostNotifications(): Boolean {
        return if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            ContextCompat.checkSelfPermission(
                this,
                Manifest.permission.POST_NOTIFICATIONS
            ) == PackageManager.PERMISSION_GRANTED
        } else {
            true
        }
    }

    private fun requestNotificationPermission() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU && !canPostNotifications()) {
            ActivityCompat.requestPermissions(
                this,
                arrayOf(Manifest.permission.POST_NOTIFICATIONS),
                1002
            )
        }
    }

    private fun setProactiveMode(enabled: Boolean) {
        val intent = Intent(this, AssistantForegroundService::class.java).apply {
            action = "SET_PROACTIVE_MODE"
            putExtra("ENABLED", enabled)
        }
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            startForegroundService(intent)
        } else {
            startService(intent)
        }
    }

    private fun setWakeMode(enabled: Boolean) {
        val intent = Intent(this, AssistantForegroundService::class.java).apply {
            action = "SET_WAKE_MODE"
            putExtra("ENABLED", enabled)
        }
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            startForegroundService(intent)
        } else {
            startService(intent)
        }
    }

    private fun openNotificationSettings() {
        try {
            val intent = Intent().apply {
                action = Settings.ACTION_APP_NOTIFICATION_SETTINGS
                putExtra(Settings.EXTRA_APP_PACKAGE, packageName)
                addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
            }
            startActivity(intent)
        } catch (_: Exception) {
            val fallbackIntent = Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS).apply {
                data = Uri.parse("package:$packageName")
                addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
            }
            startActivity(fallbackIntent)
        }
    }

    private fun isIgnoringBatteryOptimizations(): Boolean {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.M) return true
        val pm = getSystemService(POWER_SERVICE) as PowerManager
        return pm.isIgnoringBatteryOptimizations(packageName)
    }

    private fun requestIgnoreBatteryOptimizations() {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.M) return
        if (isIgnoringBatteryOptimizations()) return
        val intent = Intent(Settings.ACTION_REQUEST_IGNORE_BATTERY_OPTIMIZATIONS).apply {
            data = Uri.parse("package:$packageName")
            addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
        }
        startActivity(intent)
    }

    private fun canDrawOverlays(): Boolean {
        return AssistantOverlayController.canDrawOverlays(this)
    }

    private fun requestOverlayPermission() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M && !canDrawOverlays()) {
            val intent = Intent(
                Settings.ACTION_MANAGE_OVERLAY_PERMISSION,
                Uri.parse("package:$packageName")
            ).apply {
                addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
            }
            startActivity(intent)
        }
    }

    private fun showAssistantOverlay(): Boolean {
        if (!canDrawOverlays()) {
            requestOverlayPermission()
            return false
        }

        return try {
            AssistantOverlayController.showNow(
                applicationContext,
                status = getCurrentWaifuName(),
                transcript = "How can I help?",
                autoHideMs = 300_000L
            )
        } catch (_: Exception) {
            false
        }
    }

    private fun showOverlay(status: String, transcript: String) {
        AssistantOverlayController.show(
            applicationContext,
            status = status,
            transcript = transcript
        )
    }

    private fun updateOverlay(status: String, transcript: String) {
        AssistantOverlayController.update(
            applicationContext,
            status = status,
            transcript = transcript
        )
    }

    private fun hideOverlay() {
        AssistantOverlayController.hide()
    }

    private fun setAssistantIdleNotification() {
        if (!canPostNotifications()) return
        ensureNotificationChannels()
        val manager = getSystemService(NotificationManager::class.java)
        val openPendingIntent = buildLaunchPendingIntent(assistantNotificationId)
        val profile = NativeWaifuProfiles.current(this)
        val notification = NotificationCompat.Builder(this, assistantStatusChannelId)
            .setContentTitle("${profile.name} Assistant")
            .setContentText("${profile.name} is ready in the background")
            .setSubText("Background status")
            .setSmallIcon(R.drawable.ic_stat_waifu)
            .setLargeIcon(BitmapFactory.decodeResource(resources, profile.launcherIcon))
            .setColor(profile.accentColor)
            .setContentIntent(openPendingIntent)
            .setOngoing(true)
            .setOnlyAlertOnce(true)
            .setPriority(NotificationCompat.PRIORITY_LOW)
            .setSilent(true)
            .setCategory(NotificationCompat.CATEGORY_SERVICE)
            .build()
        manager?.notify(assistantNotificationId, notification)
    }

    private fun showListeningNotification(status: String, transcript: String, pulse: Boolean) {
        if (!canPostNotifications()) return
        ensureNotificationChannels()
        val manager = getSystemService(NotificationManager::class.java)
        val openPendingIntent = buildLaunchPendingIntent(wakeEventNotificationId)
        val profile = NativeWaifuProfiles.current(this)
        val largeIcon = BitmapFactory.decodeResource(resources, profile.launcherIcon)
        val themeColors = ThemeColorManager.getNotificationColors(this)

        val body = if (transcript.isBlank() && status.isBlank()) {
            "Listening..."
        } else if (transcript.isBlank()) {
            status
        } else if (status.isBlank() || status.equals(getCurrentWaifuName(), ignoreCase = true)) {
            transcript
        } else {
            "$status\n$transcript"
        }

        // Standard notification — clean like normal apps, no custom layout
        val mainNotification = NotificationCompat.Builder(this, assistantStatusChannelId)
            .setSmallIcon(R.drawable.ic_stat_waifu)
            .setLargeIcon(largeIcon)
            .setContentTitle(profile.name)
            .setContentText(body)
            .setStyle(NotificationCompat.BigTextStyle()
                .bigText(body)
                .setBigContentTitle(profile.name))
            .setContentIntent(openPendingIntent)
            .setColor(profile.primaryColor)
            .setOngoing(true)
            .setOnlyAlertOnce(true)
            .setPriority(NotificationCompat.PRIORITY_LOW)
            .setSilent(true)
            .setCategory(NotificationCompat.CATEGORY_STATUS)
            .setVisibility(NotificationCompat.VISIBILITY_PUBLIC)
            .build()

        manager?.notify(assistantNotificationId, mainNotification)

        if (pulse) {
            val isWakeDetection = isWakeDetectionPulse(status, transcript)
            val pulseChannel = if (isWakeDetection) wakeVibrateChannelId else wakeEventChannelId

            val wakeNotification = NotificationCompat.Builder(this, pulseChannel)
                .setSmallIcon(R.drawable.ic_stat_waifu)
                .setLargeIcon(largeIcon)
                .setContentTitle(if (isWakeDetection) "🎤 ${profile.name} heard you~" else profile.name)
                .setContentText(if (transcript.isNotBlank()) transcript else "Listening...")
                .setStyle(NotificationCompat.BigTextStyle()
                    .bigText(if (transcript.isNotBlank()) transcript else "Listening...")
                    .setBigContentTitle(if (isWakeDetection) "🎤 ${profile.name} heard you~" else profile.name))
                .setAutoCancel(true)
                .setColor(profile.accentColor)
                .setPriority(NotificationCompat.PRIORITY_HIGH)
                .setOnlyAlertOnce(false)
                .setContentIntent(openPendingIntent)
                .setDefaults(NotificationCompat.DEFAULT_LIGHTS or NotificationCompat.DEFAULT_VIBRATE)
                .setLights(profile.accentColor, 200, 400)
                .setVibrate(longArrayOf(0, 150, 100, 150, 100, 300))
                .setCategory(NotificationCompat.CATEGORY_MESSAGE)
                .setVisibility(NotificationCompat.VISIBILITY_PUBLIC)
                .build()
            manager?.notify(wakeEventNotificationId, wakeNotification)
        }
    }

    private fun isWakeDetectionPulse(status: String, transcript: String): Boolean {
        val s = status.lowercase()
        val t = transcript.lowercase()
        return s.contains("wake word") ||
            t.contains("wake word") ||
            s.contains("speak your command") ||
            t.contains("speak your command")
    }

    private fun ensureNotificationChannels() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val manager = getSystemService(NotificationManager::class.java) ?: return
            val themeColors = ThemeColorManager.getNotificationColors(this)

            // Only create channel if it doesn't exist (Android caches channels)
            if (manager.getNotificationChannel(assistantChannelId) == null) {
                val assistantChannel = NotificationChannel(
                    assistantChannelId,
                    "Assistant Mode",
                    NotificationManager.IMPORTANCE_LOW
                ).apply {
                    description = "Background service keeping ${getCurrentWaifuName()} alive"
                    setSound(null, null)
                    enableVibration(false)
                    enableLights(false)
                    setShowBadge(false)
                }
                manager.createNotificationChannel(assistantChannel)
            }

            if (manager.getNotificationChannel(assistantStatusChannelId) == null) {
                val assistantStatusChannel = NotificationChannel(
                    assistantStatusChannelId,
                    "Assistant Status",
                    NotificationManager.IMPORTANCE_LOW
                ).apply {
                    description = "Live status updates"
                    setSound(null, null)
                    enableVibration(false)
                    vibrationPattern = longArrayOf(0L)
                    enableLights(false)
                    setShowBadge(false)
                }
                manager.createNotificationChannel(assistantStatusChannel)
            }

            if (manager.getNotificationChannel(wakeEventChannelId) == null) {
                val wakeEventChannel = NotificationChannel(
                    wakeEventChannelId,
                    "💕 ${getCurrentWaifuName()} Messages",
                    NotificationManager.IMPORTANCE_HIGH
                ).apply {
                    description = "Messages and check-ins from ${getCurrentWaifuName()}"
                    setSound(notificationSoundUri(), notificationAudioAttributes())
                    enableVibration(true)
                    vibrationPattern = longArrayOf(0L, 150L, 100L, 150L)
                    enableLights(true)
                    lightColor = themeColors.accentColor
                    setShowBadge(true)
                }
                manager.createNotificationChannel(wakeEventChannel)
            }

            if (manager.getNotificationChannel(wakeVibrateChannelId) == null) {
                val wakeVibrateChannel = NotificationChannel(
                    wakeVibrateChannelId,
                    "🎤 Wake Word",
                    NotificationManager.IMPORTANCE_HIGH
                ).apply {
                    description = "Wake word detection alerts"
                    setSound(null, null)
                    enableVibration(true)
                    vibrationPattern = longArrayOf(0L, 80L, 60L, 80L)
                    enableLights(true)
                    lightColor = themeColors.secondaryColor
                    setShowBadge(false)
                }
                manager.createNotificationChannel(wakeVibrateChannel)
            }
        }
    }

    private fun buildLaunchPendingIntent(requestCode: Int): PendingIntent? {
        val launchIntent = packageManager.getLaunchIntentForPackage(packageName) ?: return null
        launchIntent.addFlags(
            Intent.FLAG_ACTIVITY_NEW_TASK or
                Intent.FLAG_ACTIVITY_SINGLE_TOP or
                Intent.FLAG_ACTIVITY_CLEAR_TOP
        )
        return PendingIntent.getActivity(
            this,
            requestCode,
            launchIntent,
            PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT
        )
    }

    private fun notificationSoundUri(): Uri {
        return Uri.parse("android.resource://$packageName/${R.raw.dar}")
    }

    private fun notificationAudioAttributes(): AudioAttributes {
        return AudioAttributes.Builder()
            .setUsage(AudioAttributes.USAGE_NOTIFICATION)
            .setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION)
            .build()
    }

    private fun setAlarm(hour: Int, minute: Int, message: String): Boolean {
        if (hour < 0 || hour > 23) return false
        return try {
            val intent = Intent(AlarmClock.ACTION_SET_ALARM).apply {
                putExtra(AlarmClock.EXTRA_HOUR, hour)
                putExtra(AlarmClock.EXTRA_MINUTES, minute)
                putExtra(AlarmClock.EXTRA_MESSAGE, message)
                putExtra(AlarmClock.EXTRA_SKIP_UI, true)  // Set alarm silently without UI
                addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
            }
            if (intent.resolveActivity(packageManager) != null) {
                startActivity(intent)
                true
            } else false
        } catch (_: Exception) {
            false
        }
    }

    private fun shareText(text: String) {
        if (text.isBlank()) return
        try {
            val intent = Intent(Intent.ACTION_SEND).apply {
                type = "text/plain"
                putExtra(Intent.EXTRA_TEXT, text)
                addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
            }
            val chooser = Intent.createChooser(intent, "Share via").apply {
                addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
            }
            startActivity(chooser)
        } catch (_: Exception) {}
    }

    private fun makePhoneCall(number: String): Boolean {
        if (number.isBlank()) return false
        return try {
            val intent = Intent(Intent.ACTION_CALL).apply {
                data = Uri.parse("tel:${number.trim()}")
                addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
            }
            startActivity(intent)
            true
        } catch (_: Exception) {
            // Fallback: open dialer
            try {
                val dialIntent = Intent(Intent.ACTION_DIAL).apply {
                    data = Uri.parse("tel:${number.trim()}")
                    addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                }
                startActivity(dialIntent)
                true
            } catch (_: Exception) { false }
        }
    }

    private fun toggleFlashlight(on: Boolean): Boolean {
        // Check CAMERA permission at runtime (required for setTorchMode)
        if (ContextCompat.checkSelfPermission(this, Manifest.permission.CAMERA)
            != PackageManager.PERMISSION_GRANTED) {
            // Request it — user will be prompted; torch will work on next attempt
            ActivityCompat.requestPermissions(this, arrayOf(Manifest.permission.CAMERA), 1003)
            return false
        }
        return try {
            val cameraManager = getSystemService(CAMERA_SERVICE) as CameraManager
            val cameraId = cameraManager.cameraIdList.firstOrNull { id ->
                val chars = cameraManager.getCameraCharacteristics(id)
                chars.get(CameraCharacteristics.FLASH_INFO_AVAILABLE) == true
            } ?: return false
            cameraManager.setTorchMode(cameraId, on)
            true
        } catch (_: Exception) { false }
    }

    private fun getBatteryLevel(): Int {
        return try {
            val bm = getSystemService(BATTERY_SERVICE) as BatteryManager
            bm.getIntProperty(BatteryManager.BATTERY_PROPERTY_CAPACITY)
        } catch (_: Exception) {
            -1
        }
    }

    private fun setTimer(seconds: Int, message: String): Boolean {
        if (seconds <= 0) return false
        return try {
            val intent = Intent(AlarmClock.ACTION_SET_TIMER).apply {
                putExtra(AlarmClock.EXTRA_LENGTH, seconds)
                putExtra(AlarmClock.EXTRA_MESSAGE, message)
                putExtra(AlarmClock.EXTRA_SKIP_UI, false)
                addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
            }
            startActivity(intent)
            true
        } catch (_: Exception) { false }
    }

    private fun setVolume(level: Int) {
        if (level < 0 || level > 100) return
        try {
            val am = getSystemService(Context.AUDIO_SERVICE) as AudioManager
            val max = am.getStreamMaxVolume(AudioManager.STREAM_MUSIC)
            val scaled = (level / 100.0 * max).toInt()
            am.setStreamVolume(AudioManager.STREAM_MUSIC, scaled, AudioManager.FLAG_SHOW_UI)
        } catch (_: Exception) {}
    }

    private fun isWifiConnected(): Boolean {
        return try {
            val cm = getSystemService(Context.CONNECTIVITY_SERVICE) as ConnectivityManager
            val network = cm.activeNetwork ?: return false
            val caps = cm.getNetworkCapabilities(network) ?: return false
            caps.hasTransport(NetworkCapabilities.TRANSPORT_WIFI)
        } catch (_: Exception) { false }
    }

    private fun sendMediaKey(action: String) {
        try {
            val keyCode = when (action) {
                "pause", "play" -> KeyEvent.KEYCODE_MEDIA_PLAY_PAUSE
                "next" -> KeyEvent.KEYCODE_MEDIA_NEXT
                "prev" -> KeyEvent.KEYCODE_MEDIA_PREVIOUS
                else -> KeyEvent.KEYCODE_MEDIA_PLAY_PAUSE
            }
            val am = getSystemService(Context.AUDIO_SERVICE) as AudioManager
            am.dispatchMediaKeyEvent(KeyEvent(KeyEvent.ACTION_DOWN, keyCode))
            am.dispatchMediaKeyEvent(KeyEvent(KeyEvent.ACTION_UP, keyCode))
        } catch (_: Exception) {}
    }

    private fun getForegroundApp(): String? {
        return try {
            if (Build.VERSION.SDK_INT < Build.VERSION_CODES.LOLLIPOP_MR1) return null
            val usm = getSystemService(Context.USAGE_STATS_SERVICE)
                as android.app.usage.UsageStatsManager
            val now = System.currentTimeMillis()
            val stats = usm.queryUsageStats(
                android.app.usage.UsageStatsManager.INTERVAL_DAILY,
                now - 10_000, now)
            stats?.maxByOrNull { it.lastTimeUsed }?.packageName
        } catch (_: Exception) { null }
    }

    private fun getNowPlayingInfo(): String? {
        return try {
            val msm = getSystemService(Context.MEDIA_SESSION_SERVICE) as MediaSessionManager
            val nlComponent = ComponentName(this,
                "com.example.anime_waifu.NotificationListener")
            val controllers = msm.getActiveSessions(nlComponent)
            val ctrl = controllers.firstOrNull() ?: return null
            val meta = ctrl.metadata ?: return null
            val title  = meta.getString(android.media.MediaMetadata.METADATA_KEY_TITLE) ?: ""
            val artist = meta.getString(android.media.MediaMetadata.METADATA_KEY_ARTIST) ?: ""
            if (title.isEmpty()) null else "$title,$artist"
        } catch (_: Exception) { null }
    }

    private fun isCharging(): Boolean {
        return try {
            val bm = getSystemService(BATTERY_SERVICE) as android.os.BatteryManager
            val status = bm.getIntProperty(android.os.BatteryManager.BATTERY_PROPERTY_STATUS)
            status == android.os.BatteryManager.BATTERY_STATUS_CHARGING ||
                status == android.os.BatteryManager.BATTERY_STATUS_FULL
        } catch (_: Exception) { false }
    }

    private fun openResolvedIntent(action: String, category: String?): Boolean {

        return try {
            val intent = Intent(action).apply {
                if (category != null) addCategory(category)
                addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
            }
            if (intent.resolveActivity(packageManager) != null) {
                startActivity(intent)
                true
            } else false
        } catch (_: Exception) { false }
    }

    private fun scheduleReminderNotification(id: String, text: String, delayMs: Long) {
        try {
            val alarmManager = getSystemService(Context.ALARM_SERVICE) as AlarmManager
            val notifIntent = Intent(this, MainActivity::class.java).apply {
                putExtra("reminder_text", text)
                putExtra("reminder_id", id)
            }
            val pending = PendingIntent.getActivity(
                this, id.hashCode(), notifIntent,
                PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT
            )
            val triggerAt = System.currentTimeMillis() + delayMs
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
                alarmManager.setExactAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, triggerAt, pending)
            } else {
                alarmManager.setExact(AlarmManager.RTC_WAKEUP, triggerAt, pending)
            }
        } catch (_: Exception) {}
    }

    private fun addCalendarEvent(title: String, date: String, time: String): Boolean {
        return try {
            val intent = Intent(Intent.ACTION_INSERT).apply {
                data = android.provider.CalendarContract.Events.CONTENT_URI
                putExtra(android.provider.CalendarContract.Events.TITLE, title)
                if (date.isNotBlank()) {
                    // Best effort: if date is parseable we add it, otherwise calendar opens clean
                    putExtra(android.provider.CalendarContract.EXTRA_EVENT_ALL_DAY, false)
                }
                addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
            }
            if (intent.resolveActivity(packageManager) != null) {
                startActivity(intent)
                true
            } else false
        } catch (_: Exception) { false }
    }

    override fun onDestroy() {
        AssistantOverlayController.hide()
        if (::onnxHelper.isInitialized) onnxHelper.close()
        super.onDestroy()
    }

    private fun getClipboardText(): String? {
        return try {
            val cm = getSystemService(Context.CLIPBOARD_SERVICE) as android.content.ClipboardManager
            val clip = cm.primaryClip ?: return null
            if (clip.itemCount == 0) return null
            clip.getItemAt(0).coerceToText(this)?.toString()
        } catch (_: Exception) { null }
    }

    @Suppress("UNCHECKED_CAST")
    private fun getRecentNotifications(): List<Map<String, String>> {
        return WaifuNotificationListenerService.getRecentNotifications(this)
    }

    private fun getPendingTransactions(): List<Map<String, String>> {
        return WaifuNotificationListenerService.getPendingTransactions(this)
    }

    private fun clearPendingTransactions() {
        WaifuNotificationListenerService.clearPendingTransactions(this)
    }

    private fun getLastSms(contact: String?): Map<String, String>? {
        if (ContextCompat.checkSelfPermission(this, Manifest.permission.READ_SMS)
            != PackageManager.PERMISSION_GRANTED) {
            ActivityCompat.requestPermissions(this, arrayOf(Manifest.permission.READ_SMS), 1004)
            return null
        }
        return try {
            val uri = android.provider.Telephony.Sms.CONTENT_URI
            val projection = arrayOf("address", "body", "date")
            val selection = if (!contact.isNullOrBlank())
                "address LIKE ?" else null
            val selectionArgs = if (!contact.isNullOrBlank())
                arrayOf("%$contact%") else null
            val cursor = contentResolver.query(
                uri, projection, selection, selectionArgs,
                "date DESC LIMIT 1"
            ) ?: return null
            cursor.use {
                if (it.moveToFirst()) {
                    mapOf(
                        "from" to (it.getString(0) ?: "Unknown"),
                        "body" to (it.getString(1) ?: "")
                    )
                } else null
            }
        } catch (_: Exception) { null }
    }

    private fun getRecentSms(limit: Int): List<Map<String, String>> {
        if (ContextCompat.checkSelfPermission(this, Manifest.permission.READ_SMS)
            != PackageManager.PERMISSION_GRANTED) {
            ActivityCompat.requestPermissions(this, arrayOf(Manifest.permission.READ_SMS), 1004)
            return emptyList()
        }
        val messages = mutableListOf<Map<String, String>>()
        return try {
            val uri = android.provider.Telephony.Sms.CONTENT_URI
            val projection = arrayOf("address", "body", "date")
            val cursor = contentResolver.query(
                uri, projection, null, null,
                "date DESC LIMIT $limit"
            ) ?: return emptyList()
            cursor.use {
                while (it.moveToNext()) {
                    messages.add(mapOf(
                        "from" to (it.getString(0) ?: "Unknown"),
                        "body" to (it.getString(1) ?: ""),
                        "date" to (it.getString(2) ?: "0")
                    ))
                }
            }
            messages
        } catch (_: Exception) { emptyList() }
    }

    private fun lookupContact(name: String): Map<String, String>? {
        if (ContextCompat.checkSelfPermission(this, Manifest.permission.READ_CONTACTS)
            != PackageManager.PERMISSION_GRANTED) {
            ActivityCompat.requestPermissions(this, arrayOf(Manifest.permission.READ_CONTACTS), 1005)
            return null
        }
        return try {
            val uri = android.provider.ContactsContract.CommonDataKinds.Phone.CONTENT_URI
            val projection = arrayOf(
                android.provider.ContactsContract.CommonDataKinds.Phone.DISPLAY_NAME,
                android.provider.ContactsContract.CommonDataKinds.Phone.NUMBER
            )
            val selection = "${android.provider.ContactsContract.CommonDataKinds.Phone.DISPLAY_NAME} LIKE ?"
            val cursor = contentResolver.query(
                uri, projection, selection, arrayOf("%$name%"), null
            ) ?: return null
            cursor.use {
                if (it.moveToFirst()) {
                    mapOf(
                        "name" to (it.getString(0) ?: name),
                        "phone" to (it.getString(1) ?: "No number")
                    )
                } else null
            }
        } catch (_: Exception) { null }
    }

    // ===== ADVANCED NOTIFICATION FEATURES =====

    private fun showProgressNotification(title: String, progress: Int, notifId: Int, channelId: String) {
        ensureNotificationChannels()
        val manager = getSystemService(NotificationManager::class.java)
        if (!canPostNotifications()) return
        
        val themeColors = ThemeColorManager.getNotificationColors(this)
        val builder = NotificationEnhancer.createProgressNotification(
            this, channelId, title, progress, false, themeColors
        )
        manager?.notify(notifId, builder.build())
    }

    private fun showInteractiveNotification(
        title: String, message: String, notifId: Int, 
        channelId: String, actions: List<String>
    ) {
        ensureNotificationChannels()
        val manager = getSystemService(NotificationManager::class.java)
        if (!canPostNotifications()) return
        
        val themeColors = ThemeColorManager.getNotificationColors(this)
        val actionList = mutableListOf<Pair<String, PendingIntent>>()
        
        for (action in actions) {
            val intent = Intent(this, MainActivity::class.java)
            val pending = PendingIntent.getActivity(
                this, action.hashCode(), intent,
                PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT
            )
            actionList.add(action to pending)
        }
        
        val builder = NotificationEnhancer.createInteractiveNotification(
            this, channelId, notifId, title, message, actionList, themeColors
        )
        manager?.notify(notifId, builder.build())
    }

    private fun showGroupedNotification(
        title: String, message: String, groupKey: String, 
        notifId: Int, channelId: String
    ) {
        ensureNotificationChannels()
        val manager = getSystemService(NotificationManager::class.java)
        if (!canPostNotifications()) return
        
        val themeColors = ThemeColorManager.getNotificationColors(this)
        val builder = NotificationEnhancer.createGroupedNotification(
            this, channelId, title, message, groupKey, themeColors, false
        )
        manager?.notify(notifId, builder.build())
    }

    private fun showInboxNotification(title: String, messages: List<String>, notifId: Int, channelId: String) {
        ensureNotificationChannels()
        val manager = getSystemService(NotificationManager::class.java)
        if (!canPostNotifications()) return
        
        val themeColors = ThemeColorManager.getNotificationColors(this)
        val builder = NotificationEnhancer.createInboxNotification(
            this, channelId, title, messages, themeColors
        )
        manager?.notify(notifId, builder.build())
    }

    private fun showHeadsUpNotification(title: String, message: String, notifId: Int, channelId: String) {
        ensureNotificationChannels()
        val manager = getSystemService(NotificationManager::class.java)
        if (!canPostNotifications()) return
        
        val themeColors = ThemeColorManager.getNotificationColors(this)
        val builder = NotificationEnhancer.createHeadsUpNotification(
            this, channelId, title, message, null, themeColors
        )
        manager?.notify(notifId, builder.build())
    }

    private fun showMessageNotification(
        sender: String, message: String, timestamp: String, 
        notifId: Int, channelId: String
    ) {
        ensureNotificationChannels()
        val manager = getSystemService(NotificationManager::class.java)
        if (!canPostNotifications()) return
        
        val themeColors = ThemeColorManager.getNotificationColors(this)
        val builder = NotificationEnhancer.createMessageNotification(
            this, channelId, sender, message, timestamp, themeColors
        )
        manager?.notify(notifId, builder.build())
    }

    private fun showBigTextNotification(title: String, bigText: String, notifId: Int, channelId: String) {
        ensureNotificationChannels()
        val manager = getSystemService(NotificationManager::class.java)
        if (!canPostNotifications()) return
        
        val themeColors = ThemeColorManager.getNotificationColors(this)
        val builder = NotificationEnhancer.createBigPictureNotification(
            this, channelId, title, bigText, themeColors
        )
        manager?.notify(notifId, builder.build())
    }

    private fun updateProgressNotification(notifId: Int, progress: Int) {
        val manager = getSystemService(NotificationManager::class.java)
        val themeColors = ThemeColorManager.getNotificationColors(this)
        val builder = NotificationEnhancer.createProgressNotification(
            this, assistantStatusChannelId, "Updating...", progress, false, themeColors
        )
        manager?.notify(notifId, builder.build())
    }
}

