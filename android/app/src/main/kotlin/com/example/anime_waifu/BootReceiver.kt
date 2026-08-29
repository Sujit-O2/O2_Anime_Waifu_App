package com.example.anime_waifu

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.util.Log

class BootReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        if (intent.action == Intent.ACTION_BOOT_COMPLETED) {
            Log.d("BootReceiver", "Device booted - starting services")
            if (CallMonitorService.isEnabled(context)) {
                CallMonitorService.start(context)
            } else {
                Log.d("BootReceiver", "Call Monitor disabled by user — not starting")
            }
            if (BlackBoxService.isRunning(context)) {
                Log.d("BootReceiver", "Black Box was running — restarting")
                BlackBoxService.start(context)
            }
            // WorkManager automatically reschedules Flutter tasks after reboot
        }
    }
}
