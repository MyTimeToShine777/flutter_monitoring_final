package com.safeguard.child

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.os.Bundle
import android.telephony.SmsMessage
import com.google.firebase.firestore.FirebaseFirestore
import java.util.Date

class SmsReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        if (intent.action == "android.provider.Telephony.SMS_RECEIVED") {
            val bundle: Bundle? = intent.extras
            if (bundle != null) {
                val pdus = bundle.get("pdus") as? Array<*>
                val format = bundle.getString("format")
                if (pdus != null) {
                    for (pdu in pdus) {
                        val smsMessage = SmsMessage.createFromPdu(pdu as ByteArray, format)
                        val sender = smsMessage.displayOriginatingAddress ?: "Unknown"
                        val body = smsMessage.messageBody ?: ""
                        val timestamp = smsMessage.timestampMillis

                        // Get device ID from shared preferences
                        val prefs = context.getSharedPreferences("FlutterSharedPreferences", Context.MODE_PRIVATE)
                        val deviceId = prefs.getString("flutter.device_id", null)

                        if (deviceId != null) {
                            val smsData = hashMapOf(
                                "sender" to sender,
                                "body" to body,
                                "timestamp" to Date(timestamp),
                                "type" to "received",
                                "isRead" to false,
                                "contactName" to sender,
                                "deviceId" to deviceId
                            )

                            FirebaseFirestore.getInstance()
                                .collection("devices")
                                .document(deviceId)
                                .collection("sms_messages")
                                .add(smsData)
                        }
                    }
                }
            }
        }
    }
}
