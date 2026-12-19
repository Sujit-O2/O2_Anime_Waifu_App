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
import android.content.ComponentName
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
import java.util.concurrent.atomic.AtomicInteger
import java.util.concurrent.atomic.AtomicLong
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

        private data class PendingSmsSend(
            val result: MethodChannel.Result,
            val number: String,
            val body: String,
            val templateId: String,
            var expectedParts: Int,
            val completedParts: MutableSet<Int> = mutableSetOf(),
            var allPartsSucceeded: Boolean = true,
            var attemptNumber: Int = 0,
            var stage: String = "sms",
            var smsDone: Boolean = false,
            var mmsDone: Boolean = false,
            var smsSucceeded: Boolean = false,
            var mmsSucceeded: Boolean = false,
        )

        private data class SmsTrackingRecord(
            val requestId: Long,
            val number: String,
            val totalParts: Int,
            val createdAt: Long,
            val sendParts: MutableList<String> = MutableList(totalParts) { "sending" },
            val deliveryParts: MutableList<String> = MutableList(totalParts) { "waiting" },
            var status: String = "sending",
            var transportStage: String = "sms",
            var smsAccepted: Boolean = false,
            var mmsAccepted: Boolean = false,
            var updatedAt: Long = createdAt,
        ) {
            fun toMap(): Map<String, Any> = mapOf(
                "requestId" to requestId,
                "number" to number,
                "totalParts" to totalParts,
                "sentParts" to sendParts.count { it == "sent" },
                "sendFailedParts" to sendParts.count { it == "failed" },
                "deliveredParts" to deliveryParts.count { it == "delivered" },
                "deliveryFailedParts" to deliveryParts.count { it == "failed" },
                "status" to status,
                "transportStage" to transportStage,
                "smsAccepted" to smsAccepted,
                "mmsAccepted" to mmsAccepted,
                "createdAt" to createdAt,
                "updatedAt" to updatedAt,
            )
        }

        private val pendingSmsSends = mutableMapOf<Long, PendingSmsSend>()
        private val smsTrackingRecords = linkedMapOf<Long, SmsTrackingRecord>()
        private val nextSmsRequestId = AtomicLong(System.currentTimeMillis())
        private val nextSmsPendingIntentCode = AtomicInteger(20_000)
        private val smsResultHandler = Handler(Looper.getMainLooper())
        private const val SMS_TRACKING_PREFS = "call_monitor_sms_tracking"
        private const val SMS_TRACKING_KEY = "records_v1"
        private const val SMS_DELIVERY_TIMEOUT_MS = 5 * 60 * 1000L
        private const val SMS_TRANSPORT_TIMEOUT_MS = 3 * 60 * 1000L

        private fun restoreSmsTracking(context: Context) {
            synchronized(smsTrackingRecords) {
                if (smsTrackingRecords.isNotEmpty()) return
                val raw = context.getSharedPreferences(SMS_TRACKING_PREFS, Context.MODE_PRIVATE)
                    .getString(SMS_TRACKING_KEY, null) ?: return
                try {
                    val array = org.json.JSONArray(raw)
                    for (i in 0 until array.length()) {
                        val obj = array.optJSONObject(i) ?: continue
                        val totalParts = obj.optInt("totalParts", 1).coerceAtLeast(1)
                        val record = SmsTrackingRecord(
                            requestId = obj.optLong("requestId"),
                            number = obj.optString("number"),
                            totalParts = totalParts,
                            createdAt = obj.optLong("createdAt"),
                            sendParts = readPartStates(obj.optJSONArray("sendParts"), totalParts, "sending"),
                            deliveryParts = readPartStates(obj.optJSONArray("deliveryParts"), totalParts, "waiting"),
                            status = obj.optString("status", "sending"),
                            transportStage = obj.optString("transportStage", "sms"),
                            smsAccepted = obj.optBoolean("smsAccepted", false),
                            mmsAccepted = obj.optBoolean("mmsAccepted", false),
                            updatedAt = obj.optLong("updatedAt"),
                        )
                        smsTrackingRecords[record.requestId] = record
                    }
                } catch (e: Exception) {
                    android.util.Log.w("Bridge", "Could not restore SMS tracking history: ${e.message}")
                }
            }
        }

        private fun readPartStates(array: org.json.JSONArray?, count: Int, fallback: String): MutableList<String> =
            MutableList(count) { index -> array?.optString(index, fallback) ?: fallback }

        private fun persistSmsTracking(context: Context) {
            val json = org.json.JSONArray()
            synchronized(smsTrackingRecords) {
                smsTrackingRecords.values.toList().takeLast(50).forEach { record ->
                    json.put(org.json.JSONObject().apply {
                        put("requestId", record.requestId)
                        put("number", record.number)
                        put("totalParts", record.totalParts)
                        put("sendParts", org.json.JSONArray(record.sendParts))
                        put("deliveryParts", org.json.JSONArray(record.deliveryParts))
                        put("status", record.status)
                        put("transportStage", record.transportStage)
                        put("smsAccepted", record.smsAccepted)
                        put("mmsAccepted", record.mmsAccepted)
                        put("createdAt", record.createdAt)
                        put("updatedAt", record.updatedAt)
                    })
                }
            }
            context.getSharedPreferences(SMS_TRACKING_PREFS, Context.MODE_PRIVATE)
                .edit().putString(SMS_TRACKING_KEY, json.toString()).apply()
        }

        private fun publishSmsTracking(context: Context, requestId: Long) {
            val snapshot = synchronized(smsTrackingRecords) {
                smsTrackingRecords[requestId]?.toMap()
            } ?: return
            persistSmsTracking(context)
            instance?.sendEvent("sms_status", snapshot)
        }

        private fun refreshSmsStatus(record: SmsTrackingRecord) {
            val preserveFallbackStatus = record.status in setOf(
                "mms_sending",
                "mms_sent",
                "both_sending",
                "all_methods_failed",
            ) || (record.status == "both_accepted" && !record.smsAccepted)
            if (record.transportStage != "sms" && preserveFallbackStatus) {
                record.updatedAt = System.currentTimeMillis()
                return
            }
            val sent = record.sendParts.count { it == "sent" }
            val sendFailed = record.sendParts.count { it == "failed" }
            val delivered = record.deliveryParts.count { it == "delivered" }
            val deliveryFailed = record.deliveryParts.count { it == "failed" }
            record.status = when {
                sendFailed > 0 -> "send_failed"
                sent < record.totalParts -> "sending"
                delivered == record.totalParts -> "delivered"
                deliveryFailed > 0 && delivered + deliveryFailed == record.totalParts -> "delivery_failed"
                delivered + deliveryFailed == record.totalParts -> "delivery_failed"
                record.status == "unconfirmed" -> "unconfirmed"
                else -> "awaiting_delivery"
            }
            record.updatedAt = System.currentTimeMillis()
        }

        private fun addSmsTracking(context: Context, requestId: Long, number: String, totalParts: Int) {
            restoreSmsTracking(context)
            synchronized(smsTrackingRecords) {
                smsTrackingRecords[requestId] = SmsTrackingRecord(
                    requestId = requestId,
                    number = number,
                    totalParts = totalParts,
                    createdAt = System.currentTimeMillis(),
                )
                while (smsTrackingRecords.size > 50) {
                    smsTrackingRecords.remove(smsTrackingRecords.keys.first())
                }
            }
            publishSmsTracking(context, requestId)
            smsResultHandler.postDelayed({
                synchronized(smsTrackingRecords) {
                    smsTrackingRecords[requestId]?.let { record ->
                        if (record.status == "awaiting_delivery") {
                            record.status = "unconfirmed"
                            record.updatedAt = System.currentTimeMillis()
                        }
                    }
                }
                publishSmsTracking(context, requestId)
            }, SMS_DELIVERY_TIMEOUT_MS)
        }

        /** Update the delivery receipt for one text segment (if the carrier sends one). */
        fun onSmsDeliveryPartResult(context: Context, requestId: Long, partIndex: Int, delivered: Boolean, statusCode: Int) {
            restoreSmsTracking(context)
            synchronized(smsTrackingRecords) {
                smsTrackingRecords[requestId]?.let { record ->
                    if (partIndex in 0 until record.totalParts) {
                        record.deliveryParts[partIndex] = if (delivered) "delivered" else "failed"
                        refreshSmsStatus(record)
                    }
                }
            }
            android.util.Log.i(
                "Bridge",
                "SMS delivery report: request=$requestId part=$partIndex delivered=$delivered status=$statusCode",
            )
            publishSmsTracking(context, requestId)
        }

        fun getSmsTracking(context: Context): List<Map<String, Any>> {
            restoreSmsTracking(context)
            val expired = mutableListOf<Long>()
            synchronized(smsTrackingRecords) {
                val now = System.currentTimeMillis()
                smsTrackingRecords.values.forEach { record ->
                    if (record.status == "awaiting_delivery" && now - record.updatedAt >= SMS_DELIVERY_TIMEOUT_MS) {
                        record.status = "unconfirmed"
                        record.updatedAt = now
                        expired.add(record.requestId)
                    }
                }
            }
            if (expired.isNotEmpty()) persistSmsTracking(context)
            return synchronized(smsTrackingRecords) {
                smsTrackingRecords.values.map { it.toMap() }
            }
        }

        /** Completes a Dart sendSms call only after Android reports its send result. */
        fun onSmsSendPartResult(
            context: Context,
            requestId: Long,
            attemptNumber: Int,
            partIndex: Int,
            resultCode: Int,
            errorCode: Int,
        ) {
            var completeRequest: MethodChannel.Result? = null
            var finalSucceeded = false
            var finalSmsSucceeded = false
            var finalMmsSucceeded = false
            var finalStage = "sms"
            var startMms = false
            var partSucceeded = resultCode == Activity.RESULT_OK
            synchronized(pendingSmsSends) {
                val pending = pendingSmsSends[requestId]
                if (pending != null && pending.attemptNumber == attemptNumber &&
                    (pending.stage == "sms" || pending.stage == "both")
                ) {
                    if (resultCode != Activity.RESULT_OK) {
                        pending.allPartsSucceeded = false
                    }
                    pending.completedParts.add(partIndex)
                    if (pending.completedParts.size >= pending.expectedParts) {
                        if (pending.stage == "sms") {
                            pending.smsDone = true
                            pending.smsSucceeded = pending.allPartsSucceeded
                            if (pending.smsSucceeded) {
                                pendingSmsSends.remove(requestId)
                                completeRequest = pending.result
                                finalSucceeded = true
                                finalStage = "sms"
                            } else {
                                pending.stage = "mms"
                                pending.attemptNumber += 1
                                startMms = true
                            }
                        } else {
                            pending.smsDone = true
                            pending.smsSucceeded = pending.allPartsSucceeded
                            if (pending.mmsDone) {
                                pendingSmsSends.remove(requestId)
                                completeRequest = pending.result
                                finalSucceeded = pending.smsSucceeded || pending.mmsSucceeded
                                finalSmsSucceeded = pending.smsSucceeded
                                finalMmsSucceeded = pending.mmsSucceeded
                                finalStage = "both"
                            }
                        }
                    }
                }
            }

            restoreSmsTracking(context)
            synchronized(smsTrackingRecords) {
                smsTrackingRecords[requestId]?.let { record ->
                    if (partIndex in 0 until record.totalParts) {
                        record.sendParts[partIndex] = if (partSucceeded) "sent" else "failed"
                        val pending = synchronized(pendingSmsSends) { pendingSmsSends[requestId] }
                        when {
                            startMms -> {
                                record.transportStage = "mms"
                                record.status = "mms_sending"
                            }
                            pending?.stage == "both" -> {
                                record.transportStage = "both"
                                record.smsAccepted = pending.smsDone && pending.smsSucceeded
                                record.mmsAccepted = pending.mmsDone && pending.mmsSucceeded
                                record.status = "both_sending"
                            }
                            finalStage == "both" -> {
                                record.smsAccepted = finalSmsSucceeded
                                record.mmsAccepted = finalMmsSucceeded
                                record.status = if (finalSucceeded) "both_accepted" else "all_methods_failed"
                                if (finalSucceeded && finalSmsSucceeded) refreshSmsStatus(record)
                            }
                            finalSucceeded -> {
                                record.smsAccepted = true
                                record.transportStage = "sms"
                                refreshSmsStatus(record)
                            }
                            else -> refreshSmsStatus(record)
                        }
                        record.updatedAt = System.currentTimeMillis()
                    }
                }
            }
            publishSmsTracking(context, requestId)

            if (resultCode != Activity.RESULT_OK) {
                android.util.Log.e(
                    "Bridge",
                    "SMS send failed: request=$requestId part=$partIndex result=$resultCode radioError=$errorCode",
                )
            } else {
                android.util.Log.i(
                    "Bridge",
                    "SMS accepted by Android for sending: request=$requestId part=$partIndex",
                )
            }
            if (startMms) {
                publishSmsTracking(context, requestId)
                startMmsAttempt(context, requestId)
            }
            if (finalStage == "both" && completeRequest != null) {
                synchronized(smsTrackingRecords) {
                    smsTrackingRecords[requestId]?.let { record ->
                        record.smsAccepted = finalSmsSucceeded
                        record.mmsAccepted = finalMmsSucceeded
                        record.transportStage = "both"
                        record.status = if (finalSucceeded) "both_accepted" else "all_methods_failed"
                        record.updatedAt = System.currentTimeMillis()
                    }
                }
                publishSmsTracking(context, requestId)
            }
            completeRequest?.success(
                mapOf(
                    "requestId" to requestId,
                    "sent" to finalSucceeded,
                    "transportStage" to finalStage,
                ),
            )
        }

        private fun startMmsAttempt(context: Context, requestId: Long) {
            val pending = synchronized(pendingSmsSends) { pendingSmsSends[requestId] } ?: return
            val attemptNumber = pending.attemptNumber
            synchronized(smsTrackingRecords) {
                smsTrackingRecords[requestId]?.let { record ->
                    record.transportStage = "mms"
                    record.status = "mms_sending"
                    record.updatedAt = System.currentTimeMillis()
                }
            }
            publishSmsTracking(context, requestId)
            scheduleTransportTimeout(context, requestId, attemptNumber, "mms")
            try {
                val smsManager = CallMonitorService.smsManagerForSelectedSim(context)
                    ?: throw IllegalStateException("No active SMS SIM")
                val image = MmsImageCardRenderer.render(context, pending.body, pending.templateId)
                val message = com.klinker.android.send_message.Message(
                    pending.body,
                    pending.number,
                    image,
                )
                val settings = com.klinker.android.send_message.Settings().apply {
                    setUseSystemSending(true)
                    setSubscriptionId(smsManager.subscriptionId)
                    setGroup(false)
                    setDeliveryReports(false)
                }
                val sentIntent = Intent(context, SmsMmsSendResultReceiver::class.java).apply {
                    action = "${context.packageName}.MMS_SENT.$requestId.$attemptNumber"
                    putExtra(SmsMmsSendResultReceiver.EXTRA_REQUEST_ID, requestId)
                    putExtra(SmsMmsSendResultReceiver.EXTRA_ATTEMPT, attemptNumber)
                }
                com.klinker.android.send_message.Transaction(context, settings)
                    .setExplicitBroadcastForSentMms(sentIntent)
                    .sendNewMessage(
                        message,
                        com.klinker.android.send_message.Transaction.NO_THREAD_ID,
                    )
                android.util.Log.i("Bridge", "MMS fallback submitted: request=$requestId attempt=$attemptNumber")
            } catch (e: Exception) {
                android.util.Log.w("Bridge", "Could not start MMS fallback: ${e.message}")
                onMmsSendPartResult(context, requestId, attemptNumber, Activity.RESULT_CANCELED)
            }
        }

        private fun startBothFallbacks(context: Context, requestId: Long) {
            val attemptNumber: Int
            synchronized(pendingSmsSends) {
                val pending = pendingSmsSends[requestId] ?: return
                pending.stage = "both"
                pending.attemptNumber += 1
                pending.expectedParts = 0
                pending.completedParts.clear()
                pending.allPartsSucceeded = true
                pending.smsDone = false
                pending.mmsDone = false
                pending.smsSucceeded = false
                pending.mmsSucceeded = false
                attemptNumber = pending.attemptNumber
            }
            synchronized(smsTrackingRecords) {
                smsTrackingRecords[requestId]?.let { record ->
                    record.transportStage = "both"
                    record.status = "both_sending"
                    record.updatedAt = System.currentTimeMillis()
                }
            }
            publishSmsTracking(context, requestId)
            scheduleTransportTimeout(context, requestId, attemptNumber, "both")
            val pending = synchronized(pendingSmsSends) { pendingSmsSends[requestId] } ?: return
            val smsManager = CallMonitorService.smsManagerForSelectedSim(context)
            if (smsManager == null) {
                onSmsAttemptStartFailure(context, requestId, attemptNumber, "No active SMS SIM")
            } else {
                try {
                    val parts = smsManager.divideMessage(pending.body)
                    synchronized(pendingSmsSends) {
                        pendingSmsSends[requestId]?.let { request ->
                            if (request.attemptNumber == attemptNumber) request.expectedParts = parts.size
                        }
                    }
                    val sentIntents = ArrayList<PendingIntent>(parts.size)
                    val deliveryIntents = ArrayList<PendingIntent>(parts.size)
                    for (index in parts.indices) {
                        sentIntents.add(newSmsSentPendingIntent(context, requestId, attemptNumber, index))
                        deliveryIntents.add(newSmsDeliveryPendingIntent(context, requestId, index))
                    }
                    if (parts.size > 1) {
                        smsManager.sendMultipartTextMessage(pending.number, null, parts, sentIntents, deliveryIntents)
                    } else {
                        smsManager.sendTextMessage(pending.number, null, pending.body, sentIntents.first(), deliveryIntents.first())
                    }
                } catch (e: Exception) {
                    onSmsAttemptStartFailure(context, requestId, attemptNumber, e.message ?: "SMS retry failed")
                }
            }
            startMmsForBoth(context, requestId, attemptNumber)
        }

        private fun startMmsForBoth(context: Context, requestId: Long, attemptNumber: Int) {
            val pending = synchronized(pendingSmsSends) { pendingSmsSends[requestId] } ?: return
            try {
                val smsManager = CallMonitorService.smsManagerForSelectedSim(context)
                    ?: throw IllegalStateException("No active SMS SIM")
                val message = com.klinker.android.send_message.Message(
                    pending.body,
                    pending.number,
                    MmsImageCardRenderer.render(context, pending.body, pending.templateId),
                )
                val settings = com.klinker.android.send_message.Settings().apply {
                    setUseSystemSending(true)
                    setSubscriptionId(smsManager.subscriptionId)
                    setGroup(false)
                    setDeliveryReports(false)
                }
                val sentIntent = Intent(context, SmsMmsSendResultReceiver::class.java).apply {
                    action = "${context.packageName}.MMS_SENT.$requestId.$attemptNumber"
                    putExtra(SmsMmsSendResultReceiver.EXTRA_REQUEST_ID, requestId)
                    putExtra(SmsMmsSendResultReceiver.EXTRA_ATTEMPT, attemptNumber)
                }
                com.klinker.android.send_message.Transaction(context, settings)
                    .setExplicitBroadcastForSentMms(sentIntent)
                    .sendNewMessage(message, com.klinker.android.send_message.Transaction.NO_THREAD_ID)
            } catch (e: Exception) {
                android.util.Log.w("Bridge", "Could not start MMS in final fallback: ${e.message}")
                onMmsSendPartResult(context, requestId, attemptNumber, Activity.RESULT_CANCELED)
            }
        }

        private fun onSmsAttemptStartFailure(context: Context, requestId: Long, attemptNumber: Int, reason: String) {
            var startMms = false
            var complete: MethodChannel.Result? = null
            var stage = "both"
            synchronized(pendingSmsSends) {
                val pending = pendingSmsSends[requestId] ?: return
                if (pending.attemptNumber != attemptNumber) return
                android.util.Log.w("Bridge", "SMS attempt could not start: request=$requestId reason=$reason")
                if (pending.stage == "sms") {
                    pending.stage = "mms"
                    pending.attemptNumber += 1
                    startMms = true
                } else {
                    pending.smsDone = true
                    pending.smsSucceeded = false
                    if (pending.mmsDone) {
                        pendingSmsSends.remove(requestId)
                        complete = pending.result
                    }
                }
            }
            if (startMms) startMmsAttempt(context, requestId)
            if (complete != null) {
                synchronized(smsTrackingRecords) {
                    smsTrackingRecords[requestId]?.let { record ->
                        record.status = if (record.mmsAccepted) "both_accepted" else "all_methods_failed"
                        record.transportStage = stage
                        record.updatedAt = System.currentTimeMillis()
                    }
                }
                publishSmsTracking(context, requestId)
                complete?.success(mapOf("requestId" to requestId, "sent" to false, "transportStage" to stage))
            }
        }

        fun onMmsSendPartResult(context: Context, requestId: Long, attemptNumber: Int, resultCode: Int) {
            var startBoth = false
            var complete: MethodChannel.Result? = null
            var accepted = false
            var finalSmsSucceeded = false
            var finalMmsSucceeded = false
            var finalStage = "mms"
            synchronized(pendingSmsSends) {
                val pending = pendingSmsSends[requestId] ?: return
                if (pending.attemptNumber != attemptNumber) return
                val succeeded = resultCode == Activity.RESULT_OK
                when (pending.stage) {
                    "mms" -> {
                        if (succeeded) {
                            pendingSmsSends.remove(requestId)
                            complete = pending.result
                            accepted = true
                        } else {
                            pending.stage = "both"
                            pending.attemptNumber += 1
                            startBoth = true
                            finalStage = "both"
                        }
                    }
                    "both" -> {
                        pending.mmsDone = true
                        pending.mmsSucceeded = succeeded
                        if (pending.smsDone) {
                            pendingSmsSends.remove(requestId)
                            complete = pending.result
                            accepted = pending.smsSucceeded || pending.mmsSucceeded
                            finalSmsSucceeded = pending.smsSucceeded
                            finalMmsSucceeded = pending.mmsSucceeded
                            finalStage = "both"
                        }
                    }
                }
            }

            synchronized(smsTrackingRecords) {
                smsTrackingRecords[requestId]?.let { record ->
                    if (finalStage == "mms" && complete != null) {
                        record.mmsAccepted = true
                        record.transportStage = "mms"
                        record.status = "mms_sent"
                    } else if (startBoth) {
                        record.transportStage = "both"
                        record.status = "both_sending"
                    } else {
                        val pending = synchronized(pendingSmsSends) { pendingSmsSends[requestId] }
                        record.transportStage = "both"
                        if (pending == null) {
                            record.smsAccepted = finalSmsSucceeded
                            record.mmsAccepted = finalMmsSucceeded
                            record.status = if (accepted) "both_accepted" else "all_methods_failed"
                            if (accepted && finalSmsSucceeded) refreshSmsStatus(record)
                        } else {
                            record.smsAccepted = pending.smsDone && pending.smsSucceeded
                            record.mmsAccepted = pending.mmsDone && pending.mmsSucceeded
                            record.status = "both_sending"
                        }
                    }
                    record.updatedAt = System.currentTimeMillis()
                }
            }
            publishSmsTracking(context, requestId)
            if (startBoth) startBothFallbacks(context, requestId)
            complete?.success(
                mapOf("requestId" to requestId, "sent" to accepted, "transportStage" to finalStage),
            )
        }

        private fun scheduleTransportTimeout(
            context: Context,
            requestId: Long,
            attemptNumber: Int,
            stage: String,
        ) {
            smsResultHandler.postDelayed({
                val current = synchronized(pendingSmsSends) { pendingSmsSends[requestId] } ?: return@postDelayed
                if (current.attemptNumber != attemptNumber || current.stage != stage) return@postDelayed
                when (stage) {
                    "sms" -> onSmsAttemptStartFailure(context, requestId, attemptNumber, "SMS result timeout")
                    "mms" -> onMmsSendPartResult(context, requestId, attemptNumber, Activity.RESULT_CANCELED)
                    "both" -> {
                        val pending = synchronized(pendingSmsSends) {
                            pendingSmsSends.remove(requestId)
                        }
                        synchronized(smsTrackingRecords) {
                            smsTrackingRecords[requestId]?.let { record ->
                                record.smsAccepted = pending?.smsSucceeded == true
                                record.mmsAccepted = pending?.mmsSucceeded == true
                                val accepted = record.smsAccepted || record.mmsAccepted
                                record.status = if (accepted) "both_accepted" else "all_methods_failed"
                                record.transportStage = "both"
                                record.updatedAt = System.currentTimeMillis()
                            }
                        }
                        publishSmsTracking(context, requestId)
                        val accepted = pending?.smsSucceeded == true || pending?.mmsSucceeded == true
                        pending?.result?.success(
                            mapOf("requestId" to requestId, "sent" to accepted, "transportStage" to "both"),
                        )
                    }
                }
            }, SMS_TRANSPORT_TIMEOUT_MS)
        }

        private fun finishSmsSend(requestId: Long, succeeded: Boolean, reason: String) {
            val pending = synchronized(pendingSmsSends) {
                pendingSmsSends.remove(requestId)
            } ?: return
            if (!succeeded) {
                android.util.Log.e("Bridge", "SMS send did not complete: request=$requestId reason=$reason")
                val context = instance?.contextForSmsTracking
                if (context != null) {
                    restoreSmsTracking(context)
                    synchronized(smsTrackingRecords) {
                        smsTrackingRecords[requestId]?.let { record ->
                            for (index in record.sendParts.indices) {
                                if (record.sendParts[index] == "sending") record.sendParts[index] = "failed"
                            }
                            refreshSmsStatus(record)
                        }
                    }
                    publishSmsTracking(context, requestId)
                }
            }
            pending.result.success(mapOf("requestId" to requestId, "sent" to succeeded))
        }

        private fun newSmsSentPendingIntent(
            context: Context,
            requestId: Long,
            attemptNumber: Int,
            partIndex: Int,
        ): PendingIntent {
            val intent = Intent(context, SmsSentResultReceiver::class.java).apply {
                action = "${context.packageName}.SMS_SENT.$requestId.$attemptNumber.$partIndex"
                putExtra(SmsSentResultReceiver.EXTRA_REQUEST_ID, requestId)
                putExtra(SmsSentResultReceiver.EXTRA_ATTEMPT, attemptNumber)
                putExtra(SmsSentResultReceiver.EXTRA_PART_INDEX, partIndex)
            }
            val flags = PendingIntent.FLAG_UPDATE_CURRENT or
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
                    PendingIntent.FLAG_IMMUTABLE
                } else {
                    0
                }
            return PendingIntent.getBroadcast(
                context,
                nextSmsPendingIntentCode.getAndIncrement(),
                intent,
                flags,
            )
        }

        private fun newSmsDeliveryPendingIntent(
            context: Context,
            requestId: Long,
            partIndex: Int,
        ): PendingIntent {
            val intent = Intent(context, SmsDeliveryResultReceiver::class.java).apply {
                action = "${context.packageName}.SMS_DELIVERED.$requestId.$partIndex"
                putExtra(SmsSentResultReceiver.EXTRA_REQUEST_ID, requestId)
                putExtra(SmsSentResultReceiver.EXTRA_PART_INDEX, partIndex)
            }
            val flags = PendingIntent.FLAG_UPDATE_CURRENT or
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
                    PendingIntent.FLAG_IMMUTABLE
                } else {
                    0
                }
            return PendingIntent.getBroadcast(
                context,
                nextSmsPendingIntentCode.getAndIncrement(),
                intent,
                flags,
            )
        }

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
            val bridge = instance ?: return false
            val delivered = synchronized(pendingEvents) {
                pendingEvents.clear()
                if (bridge.eventSink != null) {
                    bridge.sendEvent(
                        "missed_call",
                        mapOf("number" to number, "durationMs" to durationMs),
                    )
                    true
                } else {
                    false
                }
            }
            return delivered
        }

        fun drainPendingEvents() {
            val bridge = instance ?: return
            synchronized(pendingEvents) {
                if (bridge.eventSink == null) return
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
    private val contextForSmsTracking: Context
        get() = context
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
            "getSmsTracking" -> result.success(getSmsTracking(context))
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
        synchronized(pendingEvents) {
            eventSink = events
            if (events != null) drainPendingEvents()
        }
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
            val limit = call.argument<Int>("limit") ?: 20
            val notifications = WaifuNotificationListenerService
                .getRecentNotifications(context)
                .take(limit)
            result.success(notifications)
        } catch (_: Exception) {
            result.success(emptyList<Map<String, String>>())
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

    private fun sendSms(call: MethodCall, result: MethodChannel.Result) {
        val number = (call.argument<String>("number") ?: "").trim()
        val body = (call.argument<String>("body") ?: "").trim()
        val templateId = call.argument<String>("templateId") ?: "balanced"
        var requestId: Long? = null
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
            val smsManager = CallMonitorService.smsManagerForSelectedSim(context)
            if (smsManager == null) {
                android.util.Log.w("Bridge", "sendSms: no SMS SIM is available; choose a default SMS SIM in Android settings")
                result.success(false)
                return
            }
            // divideMessage accounts for GSM and Unicode segment limits. A
            // fixed 160-character check breaks emoji/UCS-2 messages above 70 chars.
            val parts = smsManager.divideMessage(body)
            val currentRequestId = nextSmsRequestId.incrementAndGet()
            requestId = currentRequestId
            addSmsTracking(context, currentRequestId, number, parts.size)
            synchronized(pendingSmsSends) {
                pendingSmsSends[currentRequestId] = PendingSmsSend(
                    result = result,
                    number = number,
                    body = body,
                    templateId = templateId,
                    expectedParts = parts.size,
                )
            }
            scheduleTransportTimeout(context, currentRequestId, 0, "sms")
            val sentIntents = ArrayList<PendingIntent>(parts.size)
            val deliveryIntents = ArrayList<PendingIntent>(parts.size)
            for (index in parts.indices) {
                sentIntents.add(newSmsSentPendingIntent(context, currentRequestId, 0, index))
                deliveryIntents.add(newSmsDeliveryPendingIntent(context, currentRequestId, index))
            }
            if (parts.size > 1) {
                smsManager.sendMultipartTextMessage(
                    number,
                    null,
                    parts,
                    sentIntents,
                    deliveryIntents,
                )
            } else {
                smsManager.sendTextMessage(number, null, body, sentIntents.first(), deliveryIntents.first())
            }
            android.util.Log.i("Bridge", "SMS submitted to selected SIM (${parts.size} part(s))")
        } catch (e: SecurityException) {
            android.util.Log.w("Bridge", "sendSms SecurityException: ${e.message}")
            requestId?.let { onSmsAttemptStartFailure(context, it, 0, "security exception") }
                ?: result.success(false)
        } catch (e: Exception) {
            android.util.Log.e("Bridge", "sendSms failed: ${e.message}", e)
            requestId?.let {
                onSmsAttemptStartFailure(context, it, 0, "${e.javaClass.simpleName}: ${e.message}")
            } ?: result.success(false)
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
                "enabled_notification_listeners",
            ) ?: return false
            val ours = setOf(
                "com.example.anime_waifu.LauncherNotificationListenerService",
                "com.example.anime_waifu.WaifuNotificationListenerService",
            )
            enabled.split(':').any { entry ->
                val component = ComponentName.unflattenFromString(entry)
                component != null &&
                    component.packageName == context.packageName &&
                    component.className in ours
            }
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
