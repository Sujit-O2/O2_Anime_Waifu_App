package com.example.anime_waifu

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.util.Log

class BootReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        if (intent.action == Intent.ACTION_BOOT_COMPLETED) {
            Log.d("BootReceiver", "Device booted - WorkManager will auto-restart tasks")
            // WorkManager automatically reschedules tasks after reboot
            // No manual intervention needed - Flutter's WorkManager handles it
        }
    }
}
