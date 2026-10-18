package com.example.anime_waifu

import android.appwidget.AppWidgetManager
import android.content.Context
import android.content.SharedPreferences
import android.widget.RemoteViews
import es.antonborri.home_widget.HomeWidgetProvider

class WaifuDashboardWidgetProvider : HomeWidgetProvider() {
    companion object {
        private fun getCurrentWaifuName(context: Context): String {
            return try {
                val flutterPrefs = context.getSharedPreferences("FlutterSharedPreferences", Context.MODE_PRIVATE)
                flutterPrefs.getString("flutter.selected_persona_v1", "Zero Two")?.replace("_", " ")
                    ?.split(" ")?.joinToString(" ") { it.replaceFirstChar { c -> c.uppercase() } } ?: "Zero Two"
            } catch (_: Exception) { "Zero Two" }
        }
    }

    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray,
        widgetData: SharedPreferences,
    ) {
        val waifuName = getCurrentWaifuName(context)
        val affectionLevel =
            WidgetSupport.readString(widgetData.getString("affection_level", null), "Her ${waifuName}")
        val affectionProgress = widgetData.getInt("affection_progress", 0).coerceIn(0, 100)
        val latestChat =
            WidgetSupport.readString(
                widgetData.getString("latest_chat", null),
                "Tap to talk to me, ${waifuName}~",
            )

        for (id in appWidgetIds) {
            val pendingIntent = WidgetSupport.launchAppPendingIntent(context, id)
            val views = RemoteViews(context.packageName, R.layout.widget_dashboard)
            WidgetSupport.setWaifuBackground(context, views, R.id.widget_bg)
            views.setTextViewText(R.id.tv_affection, "$affectionLevel  $affectionProgress%")
            views.setTextViewText(R.id.tv_latest_chat, latestChat)
            WidgetSupport.wireClicks(
                views,
                pendingIntent,
                R.id.btn_chat,
                R.id.btn_voice,
                R.id.widget_bg,
            )
            appWidgetManager.updateAppWidget(id, views)
        }
    }
}
