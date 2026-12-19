package com.example.anime_waifu

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.util.Log

class BootReceiver : BroadcastReceiver() {

    companion object {
        private const val TAG = "BootReceiver"

        // SEC-EXPORT-03: allowlist every action declared in the manifest intent-filter.
        // Any action not in this set is silently dropped — protects against
        // implicit broadcast abuse even though exported=true is required so the
        // system can deliver boot events.
        private val ALLOWED_ACTIONS = setOf(
            Intent.ACTION_BOOT_COMPLETED,           // "android.intent.action.BOOT_COMPLETED"
            Intent.ACTION_LOCKED_BOOT_COMPLETED,    // "android.intent.action.LOCKED_BOOT_COMPLETED"
            Intent.ACTION_MY_PACKAGE_REPLACED,      // "android.intent.action.MY_PACKAGE_REPLACED"
            "android.intent.action.QUICKBOOT_POWERON",
            "com.htc.intent.action.QUICKBOOT_POWERON",
        )
    }

    override fun onReceive(context: Context, intent: Intent) {
        // SEC-EXPORT-03: reject any action that is not in the declared allowlist.
        val action = intent.action ?: run {
            Log.w(TAG, "Received broadcast with null action — ignoring")
            return
        }
        if (action !in ALLOWED_ACTIONS) {
            Log.w(TAG, "Rejected: unexpected action=$action")
            return
        }

        Log.d(TAG, "Device boot event: action=$action — starting services")
        if (CallMonitorService.isEnabled(context)) {
            CallMonitorService.start(context)
        } else {
            Log.d(TAG, "Call Monitor disabled by user — not starting")
        }
        if (BlackBoxService.isRunning(context)) {
            Log.d(TAG, "Black Box was running — restarting")
            BlackBoxService.start(context)
        }
        // WorkManager automatically reschedules Flutter tasks after reboot
    }
}
