package com.safeguard.child

import android.app.admin.DevicePolicyManager
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import com.google.firebase.messaging.FirebaseMessagingService
import com.google.firebase.messaging.RemoteMessage
import com.google.firebase.firestore.FirebaseFirestore
import java.util.Date

class MyFirebaseMessagingService : FirebaseMessagingService() {

    override fun onNewToken(token: String) {
        super.onNewToken(token)
        val prefs = getSharedPreferences("FlutterSharedPreferences", Context.MODE_PRIVATE)
        val deviceId = prefs.getString("flutter.device_id", null)

        if (deviceId != null) {
            FirebaseFirestore.getInstance()
                .collection("devices")
                .document(deviceId)
                .update("fcmToken", token)
        }

        prefs.edit().putString("flutter.fcm_token", token).apply()
    }

    override fun onMessageReceived(message: RemoteMessage) {
        super.onMessageReceived(message)

        val data = message.data
        val command = data["command"] ?: return
        val commandId = data["commandId"] ?: ""

        val prefs = getSharedPreferences("FlutterSharedPreferences", Context.MODE_PRIVATE)
        val deviceId = prefs.getString("flutter.device_id", null) ?: return

        when (command) {
            "lock_device" -> {
                val dpm = getSystemService(Context.DEVICE_POLICY_SERVICE) as DevicePolicyManager
                val adminComponent = ComponentName(this, SafeGuardDeviceAdminReceiver::class.java)
                if (dpm.isAdminActive(adminComponent)) {
                    dpm.lockNow()
                    updateCommandStatus(deviceId, commandId, "completed", "Device locked successfully")
                } else {
                    updateCommandStatus(deviceId, commandId, "failed", "Device admin not activated")
                }
            }
            "sound_alarm" -> {
                try {
                    val notification = android.media.RingtoneManager.getDefaultUri(
                        android.media.RingtoneManager.TYPE_ALARM
                    )
                    val ringtone = android.media.RingtoneManager.getRingtone(applicationContext, notification)
                    ringtone?.play()

                    android.os.Handler(android.os.Looper.getMainLooper()).postDelayed({
                        ringtone?.stop()
                    }, 30000)

                    updateCommandStatus(deviceId, commandId, "completed", "Alarm sounded")
                } catch (e: Exception) {
                    updateCommandStatus(deviceId, commandId, "failed", e.message ?: "Error")
                }
            }
            "wipe_data" -> {
                val dpm = getSystemService(Context.DEVICE_POLICY_SERVICE) as DevicePolicyManager
                val adminComponent = ComponentName(this, SafeGuardDeviceAdminReceiver::class.java)
                if (dpm.isAdminActive(adminComponent)) {
                    updateCommandStatus(deviceId, commandId, "completed", "Wipe initiated")
                    dpm.wipeData(0)
                } else {
                    updateCommandStatus(deviceId, commandId, "failed", "Device admin not activated")
                }
            }
            "take_screenshot", "take_photo" -> {
                // Delegate to RemoteCommandService which has Camera2 capabilities
                ensureCommandServiceRunning()
                // Create command doc in Firestore so the service picks it up
                if (commandId.isNotEmpty()) {
                    updateCommandStatus(deviceId, commandId, "pending", "Delegated to command service")
                }
            }
            "record_audio" -> {
                // Delegate to RemoteCommandService which has MediaRecorder capabilities
                ensureCommandServiceRunning()
                if (commandId.isNotEmpty()) {
                    updateCommandStatus(deviceId, commandId, "pending", "Delegated to command service")
                }
            }
            "get_location" -> {
                updateCommandStatus(deviceId, commandId, "completed", "Location request received")
            }
            "update_settings" -> {
                val settingKey = data["settingKey"] ?: ""
                val settingValue = data["settingValue"] ?: ""
                prefs.edit().putString("flutter.$settingKey", settingValue).apply()
                updateCommandStatus(deviceId, commandId, "completed", "Setting $settingKey updated")
            }
            else -> {
                // Delegate any unknown commands to the RemoteCommandService
                ensureCommandServiceRunning()
                updateCommandStatus(deviceId, commandId, "pending", "Delegated to command service")
            }
        }
    }

    private fun ensureCommandServiceRunning() {
        val serviceIntent = Intent(this, RemoteCommandService::class.java)
        startService(serviceIntent)
    }

    private fun updateCommandStatus(deviceId: String, commandId: String, status: String, result: String) {
        if (commandId.isEmpty()) return

        FirebaseFirestore.getInstance()
            .collection("devices")
            .document(deviceId)
            .collection("commands")
            .document(commandId)
            .update(
                mapOf(
                    "status" to status,
                    "result" to mapOf("message" to result),
                    "executedAt" to com.google.firebase.Timestamp.now()
                )
            )
    }
}
