package com.example.anime_waifu

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.util.Log

/** Receives the asynchronous result from SmsManager for each SMS part. */
class SmsSentResultReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        val requestId = intent.getLongExtra(EXTRA_REQUEST_ID, -1L)
        val attemptNumber = intent.getIntExtra(EXTRA_ATTEMPT, -1)
        val partIndex = intent.getIntExtra(EXTRA_PART_INDEX, -1)
        if (requestId < 0 || attemptNumber < 0 || partIndex < 0) {
            Log.e(TAG, "SMS result broadcast had invalid request metadata")
            return
        }

        // SmsManager documents this as the literal "errorCode" extra.
        val errorCode = intent.getIntExtra(EXTRA_ERROR_CODE, -1)
        Bridge.onSmsSendPartResult(context, requestId, attemptNumber, partIndex, resultCode, errorCode)
    }

    companion object {
        const val EXTRA_REQUEST_ID = "sms_send_request_id"
        const val EXTRA_ATTEMPT = "sms_send_attempt"
        const val EXTRA_PART_INDEX = "sms_send_part_index"
        private const val EXTRA_ERROR_CODE = "errorCode"
        private const val TAG = "SmsSentResultReceiver"
    }
}

/** Receives optional carrier network reports for SMS segments. */
class SmsDeliveryResultReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        val requestId = intent.getLongExtra(SmsSentResultReceiver.EXTRA_REQUEST_ID, -1L)
        val partIndex = intent.getIntExtra(SmsSentResultReceiver.EXTRA_PART_INDEX, -1)
        if (requestId < 0 || partIndex < 0) {
            Log.e(TAG, "SMS delivery broadcast had invalid request metadata")
            return
        }

        val pdu = intent.getByteArrayExtra(EXTRA_PDU)
        if (pdu == null) {
            Log.w(TAG, "Carrier delivery report did not include a PDU")
            return
        }
        val format = intent.getStringExtra(EXTRA_FORMAT)
        val message = try {
            if (format.isNullOrBlank()) android.telephony.SmsMessage.createFromPdu(pdu)
            else android.telephony.SmsMessage.createFromPdu(pdu, format)
        } catch (e: Exception) {
            Log.w(TAG, "Could not parse SMS delivery report: ${e.message}")
            null
        }
        if (message == null) return

        val status = message.status
        Bridge.onSmsDeliveryPartResult(
            context = context,
            requestId = requestId,
            partIndex = partIndex,
            delivered = status == 0 || status == (2 shl 16),
            statusCode = status,
        )
    }

    companion object {
        private const val EXTRA_PDU = "pdu"
        private const val EXTRA_FORMAT = "format"
        private const val TAG = "SmsDeliveryResultReceiver"
    }
}

/** Receives the system MMS send callback used by the Call Monitor fallback. */
class SmsMmsSendResultReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        val requestId = intent.getLongExtra(EXTRA_REQUEST_ID, -1L)
        val attemptNumber = intent.getIntExtra(EXTRA_ATTEMPT, -1)
        if (requestId < 0 || attemptNumber < 0) {
            Log.e(TAG, "MMS result broadcast had invalid request metadata")
            return
        }
        Bridge.onMmsSendPartResult(context, requestId, attemptNumber, resultCode)
    }

    companion object {
        const val EXTRA_REQUEST_ID = "mms_send_request_id"
        const val EXTRA_ATTEMPT = "mms_send_attempt"
        private const val TAG = "SmsMmsSendResultReceiver"
    }
}
