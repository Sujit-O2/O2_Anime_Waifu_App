package com.example.anime_waifu

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.Context
import android.content.Intent
import android.net.Uri
import android.widget.RemoteViews

class AssistantWidgetProvider : AppWidgetProvider() {

    companion object {
        // SharedPreferences file the home_widget plugin writes widget data to.
        private const val HOME_WIDGET_PREFS = "HomeWidgetPreferences"
        const val EXTRA_WIDGET_ACTION = "widget_action"
        const val ACTION_VOICE_CHAT = "voice_chat"
    }

    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray
    ) {
        // Dart-pushed values (HomeWidgetService.updateBatteryLevel /
        // updateVoiceAction); fall back to the native reading when unset.
        val prefs = context.getSharedPreferences(HOME_WIDGET_PREFS, Context.MODE_PRIVATE)
        val batteryText = prefs.getString("assistant_battery_text", null)
            ?: "${WidgetSupport.batteryPercent(context)}%"
        val voiceEnabled = prefs.getBoolean("assistant_voice_enabled", true)
        val voiceRoute = prefs.getString("assistant_voice_route", "/voice-call").orEmpty()
        val voiceUri = prefs.getString(
            "assistant_voice_uri",
            "anime_waifu://action/voice_chat"
        ).orEmpty()

        // Perform this loop procedure for each App Widget that belongs to this provider
        for (appWidgetId in appWidgetIds) {
            // Create an Intent to launch MainActivity
            val intent = Intent(context, MainActivity::class.java)
            intent.action = Intent.ACTION_MAIN
            intent.addCategory(Intent.CATEGORY_LAUNCHER)

            val pendingIntent = PendingIntent.getActivity(
                context,
                0,
                intent,
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
            )

            // One-tap voice chat: same activity, carrying the deep-link
            // route + action URI in extras/data for the Dart side.
            val voiceIntent = Intent(context, MainActivity::class.java).apply {
                action = Intent.ACTION_MAIN
                addCategory(Intent.CATEGORY_LAUNCHER)
                data = Uri.parse(voiceUri)
                putExtra(EXTRA_WIDGET_ACTION, ACTION_VOICE_CHAT)
                putExtra("route", voiceRoute)
            }
            val voicePendingIntent = PendingIntent.getActivity(
                context,
                appWidgetId + 2000,
                voiceIntent,
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
            )

            // Get the layout for the App Widget and attach on-click listeners
            val views = RemoteViews(context.packageName, R.layout.widget_assistant)
            WidgetSupport.setWaifuBackground(context, views, R.id.widget_bg)
            views.setTextViewText(R.id.tv_assistant_battery, "🔋 $batteryText")
            views.setOnClickPendingIntent(R.id.widget_button, pendingIntent)
            if (voiceEnabled) {
                views.setOnClickPendingIntent(R.id.btn_voice_chat, voicePendingIntent)
            }

            // Tell the AppWidgetManager to perform an update on the current app widget
            appWidgetManager.updateAppWidget(appWidgetId, views)
        }
    }
}
