package com.example.anime_waifu

import android.service.notification.NotificationListenerService
import android.service.notification.StatusBarNotification
import android.content.Context
import android.content.SharedPreferences
import android.util.Log
import org.json.JSONArray
import org.json.JSONObject

class WaifuNotificationListenerService : NotificationListenerService() {

    override fun onNotificationPosted(sbn: StatusBarNotification) {
        val packageName = sbn.packageName
        val extras = sbn.notification.extras
        val title = extras.getString("android.title") ?: ""
        val text = extras.getCharSequence("android.text")?.toString() ?: ""

        // Filter for financial apps
        if (isFinancialApp(packageName)) {
            Log.d("WaifuNotif", "Financial notif from $packageName: $title - $text")
            saveTransactionNotif(packageName, title, text)
        }

        // Also keep track for the "read notifications" assistant command
        saveRecentNotification(packageName, text)
    }

    private fun isFinancialApp(pkg: String): Boolean {
        val financialPkgs = listOf(
            "com.google.android.apps.nbu.paisa.user", // GPay
            "com.phonepe.app", // PhonePe
            "com.paytm.business", "net.one97.paytm", // Paytm
            "com.hdfcbank.smartbuy", "com.snapwork.hdfc", // HDFC
            "com.icicibank.pockets", "com.csam.icici.paisa", // ICICI
            "com.axis.mobile", // Axis
            "com.sbi.lotusintouch", "com.sbi.upi", // SBI
            "in.amazon.mShop.android.shopping" // Amazon Pay
        )
        return financialPkgs.any { pkg.contains(it) }
    }

    private fun saveTransactionNotif(pkg: String, title: String, text: String) {
        val prefs = getSharedPreferences("financial_notifs", Context.MODE_PRIVATE)
        val raw = prefs.getString("pending_txns", "[]") ?: "[]"
        try {
            val array = JSONArray(raw)
            val obj = JSONObject().apply {
                put("pkg", pkg)
                put("title", title)
                put("text", text)
                put("time", System.currentTimeMillis())
            }
            array.put(obj)
            
            // Keep only last 50
            val start = if (array.length() > 50) array.length() - 50 else 0
            val newArray = JSONArray()
            for (i in start until array.length()) {
                newArray.put(array.get(i))
            }
            
            prefs.edit().putString("pending_txns", newArray.toString()).apply()
        } catch (e: Exception) {
            Log.e("WaifuNotif", "Error saving txn: ${e.message}")
        }
    }

    private fun saveRecentNotification(pkg: String, text: String) {
        // Shared logic for the assistant to "read my notifications"
        val prefs = getSharedPreferences("recent_notifications", Context.MODE_PRIVATE)
        val raw = prefs.getString("list", "[]") ?: "[]"
        try {
            val array = JSONArray(raw)
            val obj = JSONObject().apply {
                put("app", pkg)
                put("text", text)
                put("time", System.currentTimeMillis())
            }
            array.put(obj)
            
            val newArray = JSONArray()
            val start = if (array.length() > 20) array.length() - 20 else 0
            for (i in start until array.length()) {
                newArray.put(array.get(i))
            }
            prefs.edit().putString("list", newArray.toString()).apply()
        } catch (e: Exception) { Log.e("WaifuNotif", "Error saving recent notification: ${e.message}") }
    }

    companion object {
        @JvmStatic
        fun getRecentNotifications(context: Context): List<Map<String, String>> {
            val prefs = context.getSharedPreferences("recent_notifications", Context.MODE_PRIVATE)
            val raw = prefs.getString("list", "[]") ?: "[]"
            val list = mutableListOf<Map<String, String>>()
            try {
                val array = JSONArray(raw)
                for (i in 0 until array.length()) {
                    val obj = array.getJSONObject(i)
                    list.add(mapOf(
                        "app" to obj.getString("app"),
                        "text" to obj.getString("text")
                    ))
                }
            } catch (e: Exception) { Log.e("WaifuNotif", "Error reading recent notifications: ${e.message}") }
            return list.reversed()
        }

        @JvmStatic
        fun getPendingTransactions(context: Context): List<Map<String, String>> {
            val prefs = context.getSharedPreferences("financial_notifs", Context.MODE_PRIVATE)
            val raw = prefs.getString("pending_txns", "[]") ?: "[]"
            val list = mutableListOf<Map<String, String>>()
            try {
                val array = JSONArray(raw)
                for (i in 0 until array.length()) {
                    val obj = array.getJSONObject(i)
                    list.add(mapOf(
                        "pkg" to obj.getString("pkg"),
                        "title" to obj.getString("title"),
                        "text" to obj.getString("text"),
                        "time" to obj.getLong("time").toString()
                    ))
                }
            } catch (e: Exception) { Log.e("WaifuNotif", "Error reading pending transactions: ${e.message}") }
            return list.reversed()
        }
        
        @JvmStatic
        fun clearPendingTransactions(context: Context) {
            context.getSharedPreferences("financial_notifs", Context.MODE_PRIVATE)
                .edit().putString("pending_txns", "[]").apply()
        }
    }
}
