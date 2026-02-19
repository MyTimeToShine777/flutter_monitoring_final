package com.safeguard.child

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.telephony.TelephonyManager
import com.google.firebase.firestore.FirebaseFirestore
import java.util.Date

class CallReceiver : BroadcastReceiver() {
    companion object {
        private var lastState = TelephonyManager.CALL_STATE_IDLE
        private var callStartTime: Long = 0
        private var incomingNumber: String? = null
        private var isIncoming = false
    }

    override fun onReceive(context: Context, intent: Intent) {
        if (intent.action == TelephonyManager.ACTION_PHONE_STATE_CHANGED) {
            val stateStr = intent.getStringExtra(TelephonyManager.EXTRA_STATE)
            val number = intent.getStringExtra(TelephonyManager.EXTRA_INCOMING_NUMBER)

            val state = when (stateStr) {
                TelephonyManager.EXTRA_STATE_IDLE -> TelephonyManager.CALL_STATE_IDLE
                TelephonyManager.EXTRA_STATE_OFFHOOK -> TelephonyManager.CALL_STATE_OFFHOOK
                TelephonyManager.EXTRA_STATE_RINGING -> TelephonyManager.CALL_STATE_RINGING
                else -> TelephonyManager.CALL_STATE_IDLE
            }

            onCallStateChanged(context, state, number)
        }
    }

    private fun onCallStateChanged(context: Context, state: Int, number: String?) {
        if (lastState == state) return

        when (state) {
            TelephonyManager.CALL_STATE_RINGING -> {
                // Incoming call started
                isIncoming = true
                incomingNumber = number
                callStartTime = System.currentTimeMillis()
            }
            TelephonyManager.CALL_STATE_OFFHOOK -> {
                if (lastState == TelephonyManager.CALL_STATE_RINGING) {
                    // Incoming call answered
                    isIncoming = true
                } else {
                    // Outgoing call started
                    isIncoming = false
                    callStartTime = System.currentTimeMillis()
                    if (number != null) incomingNumber = number
                }
            }
            TelephonyManager.CALL_STATE_IDLE -> {
                if (lastState == TelephonyManager.CALL_STATE_RINGING) {
                    // Missed call
                    saveCallLog(context, "missed", 0)
                } else if (lastState == TelephonyManager.CALL_STATE_OFFHOOK) {
                    // Call ended
                    val duration = (System.currentTimeMillis() - callStartTime) / 1000
                    val type = if (isIncoming) "incoming" else "outgoing"
                    saveCallLog(context, type, duration)
                }
            }
        }
        lastState = state
    }

    private fun saveCallLog(context: Context, callType: String, duration: Long) {
        val prefs = context.getSharedPreferences("FlutterSharedPreferences", Context.MODE_PRIVATE)
        val deviceId = prefs.getString("flutter.device_id", null)

        if (deviceId != null) {
            val callData = hashMapOf(
                "number" to (incomingNumber ?: "Unknown"),
                "type" to callType,
                "duration" to duration,
                "timestamp" to Date(),
                "contactName" to (incomingNumber ?: "Unknown"),
                "deviceId" to deviceId
            )

            FirebaseFirestore.getInstance()
                .collection("devices")
                .document(deviceId)
                .collection("call_logs")
                .add(callData)
        }
    }
}
