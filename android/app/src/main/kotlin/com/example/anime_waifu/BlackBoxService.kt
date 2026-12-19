package com.example.anime_waifu

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.app.Service
import android.app.usage.UsageStatsManager
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.IntentFilter
import android.content.pm.ServiceInfo
import android.net.ConnectivityManager
import android.net.NetworkCapabilities
import android.net.TrafficStats
import android.os.BatteryManager
import android.os.Build
import android.os.Environment
import android.os.Handler
import android.os.IBinder
import android.os.Looper
import android.os.Process
import android.os.StatFs
import android.os.SystemClock
import android.util.Log
import androidx.core.app.NotificationCompat
import org.json.JSONObject
import java.io.File

/**
 * "Phone Black Box" — continuously records small, privacy-local telemetry
 * snapshots into a ring-buffer log (no upload, no network). Each snapshot has
 * battery, charging, temperature, RAM, CPU, network counters, connectivity,
 * Bluetooth state, storage, screen state, foreground app, low-memory flag and
 * an optional event tag (screen_on/off, charging_on/off, start).
 *
 * The app can later query the log and run backward root-cause analysis
 * ("why was my phone slow at 11:43?").
 */
class BlackBoxService : Service() {

    companion object {
        private const val TAG = "BlackBoxService"
        private const val CHANNEL_ID = "black_box_channel_v1"
        private const val NOTIFICATION_ID = 3009
        private const val PREFS = "black_box_prefs"
        private const val KEY_RUNNING = "running"
        private const val SAMPLE_MS = 15_000L
        private const val SAMPLE_MS_IDLE = 60_000L
        private const val MAX_LINES = 300_000
        private const val KEEP_LINES = 180_000

        @Volatile
        var running = false
            private set

        fun start(context: Context) {
            running = true
            context.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
                .edit().putBoolean(KEY_RUNNING, true).apply()
            val intent = Intent(context, BlackBoxService::class.java)
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                context.startForegroundService(intent)
            } else {
                context.startService(intent)
            }
        }

        fun stop(context: Context) {
            running = false
            context.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
                .edit().putBoolean(KEY_RUNNING, false).apply()
            context.stopService(Intent(context, BlackBoxService::class.java))
        }

        fun isRunning(context: Context): Boolean =
            running && context.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
                .getBoolean(KEY_RUNNING, false)
    }

    private val mainHandler = Handler(Looper.getMainLooper())
    private var screenOn = true
    private var lastCpuIdle = -1L
    private var lastCpuTotal = -1L
    private var lastProcessCpuMs = -1L
    private var lastProcessWallMs = -1L
    private var lastHardwareActive = -1L
    private var lastHardwareTotal = -1L
    private var lastRx = -1L
    private var lastTx = -1L
    private var writeCount = 0
    private var logFile: File? = null

    private val screenReceiver = object : BroadcastReceiver() {
        override fun onReceive(c: Context?, i: Intent?) {
            when (i?.action) {
                Intent.ACTION_SCREEN_ON -> {
                    screenOn = true
                    writeSnapshot("screen_on")
                }
                Intent.ACTION_SCREEN_OFF -> {
                    screenOn = false
                    writeSnapshot("screen_off")
                }
                Intent.ACTION_POWER_CONNECTED -> writeSnapshot("charging_on")
                Intent.ACTION_POWER_DISCONNECTED -> writeSnapshot("charging_off")
            }
        }
    }

    override fun onCreate() {
        super.onCreate()
        createChannel()
        val dir = File(filesDir, "blackbox")
        dir.mkdirs()
        logFile = File(dir, "blackbox.jsonl")
        val filter = IntentFilter().apply {
            addAction(Intent.ACTION_SCREEN_ON)
            addAction(Intent.ACTION_SCREEN_OFF)
            addAction(Intent.ACTION_POWER_CONNECTED)
            addAction(Intent.ACTION_POWER_DISCONNECTED)
        }
        registerReceiver(screenReceiver, filter)
        val (idle, total) = readCpu()
        lastCpuIdle = idle
        lastCpuTotal = total
        lastProcessCpuMs = Process.getElapsedCpuTime()
        lastProcessWallMs = SystemClock.elapsedRealtime()
        lastRx = TrafficStats.getTotalRxBytes()
        lastTx = TrafficStats.getTotalTxBytes()
    }

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        val notification = buildNotification()
        try {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
                startForeground(
                    NOTIFICATION_ID, notification,
                    ServiceInfo.FOREGROUND_SERVICE_TYPE_DATA_SYNC
                )
            } else {
                @Suppress("DEPRECATION")
                startForeground(NOTIFICATION_ID, notification)
            }
        } catch (e: Exception) {
            Log.w(TAG, "startForeground failed: ${e.message}")
        }
        running = true
        writeSnapshot("start")
        scheduleSample()
        return START_STICKY
    }

    private fun scheduleSample() {
        mainHandler.postDelayed({ sampleAndReschedule() }, SAMPLE_MS)
    }

    private fun sampleAndReschedule() {
        if (!running) return
        writeSnapshot("")
        scheduleSample()
    }

    private fun buildSnapshot(ev: String): JSONObject {
        val now = System.currentTimeMillis()

        // Battery (temperature/status come from the sticky ACTION_BATTERY_CHANGED
        // broadcast; getIntProperty only exposes capacity/charge/current).
        val bm = getSystemService(Context.BATTERY_SERVICE) as BatteryManager
        val batIntent = registerReceiver(null, IntentFilter(Intent.ACTION_BATTERY_CHANGED))
        val rawLevel = batIntent?.getIntExtra(BatteryManager.EXTRA_LEVEL, -1) ?: -1
        val scale = batIntent?.getIntExtra(BatteryManager.EXTRA_SCALE, -1) ?: -1
        val bat = if (rawLevel >= 0 && scale > 0) {
            (rawLevel * 100 / scale)
        } else {
            bm.getIntProperty(BatteryManager.BATTERY_PROPERTY_CAPACITY)
        }
        val status = batIntent?.getIntExtra(BatteryManager.EXTRA_STATUS, -1) ?: -1
        val charging = bm.isCharging ||
            status == BatteryManager.BATTERY_STATUS_CHARGING ||
            status == BatteryManager.BATTERY_STATUS_FULL
        val btempRaw = batIntent?.getIntExtra(BatteryManager.EXTRA_TEMPERATURE, -1) ?: -1
        val btemp = if (btempRaw > 0) btempRaw / 10.0 else 0.0
        val chg = if (!charging) 0 else if (status == BatteryManager.BATTERY_STATUS_FULL) 3 else 1

        // Memory
        val am = getSystemService(Context.ACTIVITY_SERVICE) as android.app.ActivityManager
        val mi = android.app.ActivityManager.MemoryInfo()
        am.getMemoryInfo(mi)
        val memU = (mi.totalMem - mi.availMem) / (1024 * 1024)
        val memT = mi.totalMem / (1024 * 1024)
        val low = mi.lowMemory

        // CPU
        val (idle, total) = readCpu()
        var cpu = 0.0
        if (lastCpuTotal >= 0 && total > lastCpuTotal) {
            val dIdle = (idle - lastCpuIdle).toDouble()
            val dTotal = (total - lastCpuTotal).toDouble()
            cpu = (1.0 - (dIdle / dTotal)) * 100.0
            if (cpu < 0) cpu = 0.0
            if (cpu > 100) cpu = 100.0
        }
        var cpuSource = "stat"
        var hardware = 0.0
        var frequency = 0.0
        var load = 0.0
        var process = 0.0
        if (cpu <= 0.0) {
            hardware = hardwareCpuPercent()
            frequency = cpuFrequencyPercent()
            load = loadAveragePercent()
            process = processCpuPercent()
            cpu = maxOf(hardware, frequency, load, process)
            cpuSource = when (cpu) {
                hardware -> "hardware"
                frequency -> "frequency"
                load -> "loadavg"
                else -> "process"
            }
        }
        Log.d(
            "BlackBoxService",
            "cpu=$cpu source=$cpuSource hw=$hardware freq=$frequency load=$load proc=$process",
        )
        lastCpuIdle = idle
        lastCpuTotal = total

        // Network counters
        val rx = TrafficStats.getTotalRxBytes()
        val tx = TrafficStats.getTotalTxBytes()
        lastRx = rx
        lastTx = tx

        val net = connectivityType()
        val bt = bluetoothState()
        val st = StatFs(Environment.getDataDirectory().path)
        val stFree = (st.availableBytes / (1024 * 1024)).toInt()
        val stTot = (st.totalBytes / (1024 * 1024)).toInt()
        val fg = foregroundApp()

        val j = JSONObject()
        j.put("t", now)
        j.put("bat", bat)
        j.put("chg", chg)
        j.put("btemp", Math.round(btemp * 10.0) / 10.0)
        j.put("memU", memU)
        j.put("memT", memT)
        j.put("cpu", Math.round(cpu * 10.0) / 10.0)
        j.put("rx", rx)
        j.put("tx", tx)
        j.put("net", net)
        j.put("bt", bt)
        j.put("stFree", stFree)
        j.put("stTot", stTot)
        j.put("scr", if (screenOn) 1 else 0)
        j.put("fg", fg)
        j.put("low", low)
        j.put("ev", ev)
        return j
    }

    private fun writeSnapshot(ev: String) {
        try {
            val j = buildSnapshot(ev)
            logFile?.appendText(j.toString() + "\n")
            writeCount++
            if (writeCount % 2000 == 0) trimFile()
            Bridge.sendBlackBoxEvent(jsonToMap(j))
        } catch (e: Exception) {
            Log.w(TAG, "write failed: ${e.message}")
        }
    }

    private fun trimFile() {
        try {
            val f = logFile ?: return
            val lines = f.readLines()
            if (lines.size > MAX_LINES) {
                f.writeText(lines.takeLast(KEEP_LINES).joinToString("\n", postfix = "\n"))
            }
        } catch (_: Exception) {
        }
    }

    private fun jsonToMap(j: JSONObject): Map<String, Any> {
        val map = mutableMapOf<String, Any>()
        val it = j.keys()
        while (it.hasNext()) {
            val k = it.next()
            map[k] = j.get(k)
        }
        return map
    }

    private fun readCpu(): Pair<Long, Long> {
        return try {
            val line = File("/proc/stat").bufferedReader().use { r ->
                var l = r.readLine()
                while (l != null && !l.startsWith("cpu ")) l = r.readLine()
                l
            } ?: return 0L to 0L
            val parts = line.split(Regex("\\s+")).drop(1).mapNotNull { it.toLongOrNull() }
            val idle = (parts.getOrNull(3) ?: 0L) + (parts.getOrNull(4) ?: 0L)
            val total = parts.sum()
            idle to total
        } catch (_: Exception) {
            0L to 0L
        }
    }

    private fun loadAveragePercent(): Double {
        return try {
            val load = File("/proc/loadavg")
                .readText()
                .trim()
                .split(Regex("\\s+"))
                .firstOrNull()
                ?.toDoubleOrNull() ?: 0.0
            val cores = Runtime.getRuntime().availableProcessors().coerceAtLeast(1)
            (load / cores * 100.0).coerceIn(0.0, 100.0)
        } catch (_: Exception) {
            0.0
        }
    }

    private fun hardwareCpuPercent(): Double {
        return try {
            val manager = getSystemService(android.os.HardwarePropertiesManager::class.java)
                ?: return 0.0
            val usages = manager.cpuUsages ?: return 0.0
            var active = 0L
            var total = 0L
            for (usage in usages) {
                active += usage.active
                total += usage.total
            }
            var pct = 0.0
            if (lastHardwareActive >= 0 && total > lastHardwareTotal) {
                pct = ((active - lastHardwareActive).toDouble() /
                    (total - lastHardwareTotal).toDouble() * 100.0)
                    .coerceIn(0.0, 100.0)
            }
            lastHardwareActive = active
            lastHardwareTotal = total
            pct
        } catch (_: Exception) {
            0.0
        }
    }

    private fun cpuFrequencyPercent(): Double {
        return try {
            val cpuDirs = File("/sys/devices/system/cpu").listFiles { file ->
                file.isDirectory && Regex("cpu\\d+").matches(file.name)
            }.orEmpty()
            var sum = 0.0
            var count = 0
            for (dir in cpuDirs) {
                val current = readLongFile(File(dir, "cpufreq/scaling_cur_freq")) ?: continue
                val max = readLongFile(File(dir, "cpufreq/cpuinfo_max_freq")) ?: continue
                if (max < 100_000L) continue
                sum += (current.toDouble() / max.toDouble() * 100.0).coerceIn(0.0, 100.0)
                count++
            }
            if (count == 0) 0.0 else sum / count
        } catch (_: Exception) {
            0.0
        }
    }

    private fun readLongFile(file: File): Long? {
        return try {
            if (!file.exists()) null else file.readText().trim().toLongOrNull()
        } catch (_: Exception) {
            null
        }
    }

    private fun processCpuPercent(): Double {
        val cpuMs = Process.getElapsedCpuTime()
        val wallMs = SystemClock.elapsedRealtime()
        var pct = 0.0
        if (lastProcessCpuMs >= 0 && wallMs > lastProcessWallMs) {
            pct = ((cpuMs - lastProcessCpuMs).toDouble() /
                (wallMs - lastProcessWallMs).toDouble() * 100.0)
                .coerceIn(0.0, 100.0)
        }
        lastProcessCpuMs = cpuMs
        lastProcessWallMs = wallMs
        return pct
    }

    private fun connectivityType(): String {
        return try {
            val cm = getSystemService(Context.CONNECTIVITY_SERVICE) as ConnectivityManager
            val caps = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
                cm.getNetworkCapabilities(cm.activeNetwork)
            } else null
            when {
                caps?.hasTransport(NetworkCapabilities.TRANSPORT_WIFI) == true -> "wifi"
                caps?.hasTransport(NetworkCapabilities.TRANSPORT_CELLULAR) == true -> "mobile"
                caps?.hasTransport(NetworkCapabilities.TRANSPORT_ETHERNET) == true -> "ethernet"
                else -> "none"
            }
        } catch (_: Exception) {
            "none"
        }
    }

    private fun bluetoothState(): Int {
        return try {
            val bm = getSystemService(Context.BLUETOOTH_SERVICE) as? android.bluetooth.BluetoothManager
            bm?.adapter?.state ?: -1
        } catch (_: Exception) {
            -1
        }
    }

    private fun foregroundApp(): String {
        return try {
            val usm = getSystemService(Context.USAGE_STATS_SERVICE) as UsageStatsManager
            val now = System.currentTimeMillis()
            val stats = usm.queryUsageStats(
                UsageStatsManager.INTERVAL_DAILY, now - 3000, now
            )
            stats.maxByOrNull { it.lastTimeUsed }?.packageName ?: ""
        } catch (_: Exception) {
            ""
        }
    }

    private fun createChannel() {
        val channel = NotificationChannel(
            CHANNEL_ID, "Phone Black Box",
            NotificationManager.IMPORTANCE_LOW
        ).apply {
            setShowBadge(false)
            setSound(null, null)
            enableVibration(false)
        }
        getSystemService(NotificationManager::class.java)?.createNotificationChannel(channel)
    }

    private fun buildNotification(): Notification {
        val intent = packageManager.getLaunchIntentForPackage(packageName)
        val pi = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
            PendingIntent.getActivity(
                this, 3010, intent,
                PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT
            )
        } else {
            PendingIntent.getActivity(this, 3010, intent, PendingIntent.FLAG_UPDATE_CURRENT)
        }
        return NotificationCompat.Builder(this, CHANNEL_ID)
            .setContentTitle("Phone Black Box")
            .setContentText("Recording device telemetry locally")
            .setSmallIcon(android.R.drawable.ic_menu_info_details)
            .setOngoing(true)
            .setContentIntent(pi)
            .setPriority(NotificationCompat.PRIORITY_LOW)
            .setCategory(NotificationCompat.CATEGORY_SERVICE)
            .build()
    }

    override fun onDestroy() {
        running = false
        try {
            unregisterReceiver(screenReceiver)
        } catch (_: Exception) {
        }
        super.onDestroy()
    }

    override fun onBind(intent: Intent?): IBinder? = null
}
