package com.safeguard.child

import android.app.Service
import android.app.admin.DevicePolicyManager
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.hardware.camera2.CameraCaptureSession
import android.hardware.camera2.CameraCharacteristics
import android.hardware.camera2.CameraDevice
import android.hardware.camera2.CameraManager
import android.hardware.camera2.CaptureRequest
import android.media.ImageReader
import android.media.MediaRecorder
import android.net.Uri
import android.os.Build
import android.os.Handler
import android.os.HandlerThread
import android.os.IBinder
import android.os.Looper
import android.util.Log
import com.google.firebase.firestore.FirebaseFirestore
import com.google.firebase.firestore.ListenerRegistration
import com.google.firebase.storage.FirebaseStorage
import java.io.File
import java.io.FileOutputStream
import java.text.SimpleDateFormat
import java.util.Date
import java.util.Locale

/**
 * Remote Command Service
 * ======================
 * Background service that listens for pending remote commands
 * in Firestore and executes them on the device.
 *
 * Supported commands:
 * - lock_device: Lock the screen using DevicePolicyManager
 * - wipe_data: Factory reset using DevicePolicyManager
 * - take_photo: Capture photo using Camera2 API (front camera)
 * - record_audio: Record ambient audio using MediaRecorder
 * - take_screenshot: Capture screen (requires MediaProjection - handled via FCM)
 * - update_settings: Update device monitoring settings
 */
class RemoteCommandService : Service() {

    companion object {
        private const val TAG = "RemoteCommandService"
    }

    private val firestore = FirebaseFirestore.getInstance()
    private val storage = FirebaseStorage.getInstance()
    private var commandListener: ListenerRegistration? = null
    private var deviceId: String? = null
    private var cameraDevice: CameraDevice? = null
    private var mediaRecorder: MediaRecorder? = null
    private var backgroundThread: HandlerThread? = null
    private var backgroundHandler: Handler? = null

    override fun onBind(intent: Intent?): IBinder? = null

    override fun onCreate() {
        super.onCreate()
        startBackgroundThread()
    }

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        // Flutter's shared_preferences plugin stores in FlutterSharedPreferences with flutter. prefix
        val prefs = getSharedPreferences("FlutterSharedPreferences", Context.MODE_PRIVATE)
        deviceId = prefs.getString("flutter.device_id", null)

        if (deviceId != null) {
            startListeningForCommands()
        } else {
            Log.w(TAG, "No device ID found, stopping service")
            stopSelf()
        }

        return START_STICKY
    }

    override fun onDestroy() {
        commandListener?.remove()
        stopBackgroundThread()
        releaseCamera()
        releaseRecorder()
        super.onDestroy()
    }

    private fun startBackgroundThread() {
        backgroundThread = HandlerThread("CameraBackground").also { it.start() }
        backgroundHandler = Handler(backgroundThread!!.looper)
    }

    private fun stopBackgroundThread() {
        backgroundThread?.quitSafely()
        try {
            backgroundThread?.join()
            backgroundThread = null
            backgroundHandler = null
        } catch (e: InterruptedException) {
            Log.e(TAG, "Background thread join interrupted", e)
        }
    }

    /**
     * Listen for pending commands in Firestore
     * NOTE: Disabled — Dart TrackingService handles commands to prevent double execution.
     * Kotlin-side methods (executeTakePhoto, executeRecordAudio) are called via MethodChannel.
     */
    private fun startListeningForCommands() {
        // Command listening is handled by Dart's TrackingService._startCommandListener()
        // to prevent double command execution. This method is intentionally empty.
        Log.d(TAG, "Command listening delegated to Dart TrackingService")
    }

    /**
     * Execute a command based on its type
     */
    private fun executeCommand(
        commandType: String,
        commandId: String,
        data: Map<String, Any>
    ) {
        try {
            when (commandType) {
                "lockDevice", "lock_device" -> executeLockDevice(commandId)
                "wipeData", "wipe_data" -> executeWipeData(commandId)
                "takePhoto", "take_photo", "take_screenshot" -> executeTakePhoto(commandId)
                "recordAudio", "record_audio" -> {
                    val duration = (data["data"] as? Map<*, *>)?.get("duration") as? Long ?: 30
                    executeRecordAudio(commandId, duration.toInt())
                }
                "updateLocation", "update_location", "get_location" -> {
                    // Location is handled by the tracking service, just mark complete
                    updateCommandStatus(commandId, "completed", mapOf("message" to "Location update triggered"))
                }
                "enableKeylogger", "enable_keylogger" -> {
                    updateCommandStatus(commandId, "completed", mapOf("message" to "Keylogger enabled"))
                }
                "disableKeylogger", "disable_keylogger" -> {
                    updateCommandStatus(commandId, "completed", mapOf("message" to "Keylogger disabled"))
                }
                else -> {
                    Log.w(TAG, "Unknown command type: $commandType")
                    updateCommandStatus(commandId, "failed", mapOf("error" to "Unknown command: $commandType"))
                }
            }
        } catch (e: Exception) {
            Log.e(TAG, "Command execution failed: $commandType", e)
            updateCommandStatus(commandId, "failed", mapOf("error" to (e.message ?: "Unknown error")))
        }
    }

    // ═══════════════════════════════════════════
    // LOCK DEVICE
    // ═══════════════════════════════════════════

    private fun executeLockDevice(commandId: String) {
        val dpm = getSystemService(Context.DEVICE_POLICY_SERVICE) as DevicePolicyManager
        val adminComponent = ComponentName(this, SafeGuardDeviceAdminReceiver::class.java)

        if (dpm.isAdminActive(adminComponent)) {
            dpm.lockNow()
            updateCommandStatus(commandId, "completed", mapOf("message" to "Device locked successfully"))
        } else {
            updateCommandStatus(commandId, "failed", mapOf("error" to "Device admin not activated"))
        }
    }

    // ═══════════════════════════════════════════
    // WIPE DATA
    // ═══════════════════════════════════════════

    private fun executeWipeData(commandId: String) {
        val dpm = getSystemService(Context.DEVICE_POLICY_SERVICE) as DevicePolicyManager
        val adminComponent = ComponentName(this, SafeGuardDeviceAdminReceiver::class.java)

        if (dpm.isAdminActive(adminComponent)) {
            updateCommandStatus(commandId, "completed", mapOf("message" to "Wipe initiated"))
            // CAUTION: This performs a factory reset
            dpm.wipeData(0)
        } else {
            updateCommandStatus(commandId, "failed", mapOf("error" to "Device admin not activated"))
        }
    }

    // ═══════════════════════════════════════════
    // TAKE PHOTO (Camera2 API - Front Camera)
    // ═══════════════════════════════════════════

    private fun executeTakePhoto(commandId: String) {
        val cameraManager = getSystemService(Context.CAMERA_SERVICE) as CameraManager

        // Find front-facing camera
        var frontCameraId: String? = null
        for (cameraId in cameraManager.cameraIdList) {
            val characteristics = cameraManager.getCameraCharacteristics(cameraId)
            val facing = characteristics.get(CameraCharacteristics.LENS_FACING)
            if (facing == CameraCharacteristics.LENS_FACING_FRONT) {
                frontCameraId = cameraId
                break
            }
        }

        if (frontCameraId == null) {
            // Fall back to any available camera
            frontCameraId = cameraManager.cameraIdList.firstOrNull()
        }

        if (frontCameraId == null) {
            updateCommandStatus(commandId, "failed", mapOf("error" to "No camera available"))
            return
        }

        val imageReader = ImageReader.newInstance(640, 480, android.graphics.ImageFormat.JPEG, 1)
        imageReader.setOnImageAvailableListener(ImageReader.OnImageAvailableListener { reader ->
            val image = reader.acquireLatestImage()
            if (image != null) {
                val buffer = image.planes[0].buffer
                val bytes = ByteArray(buffer.remaining())
                buffer.get(bytes)
                image.close()

                // Save to temp file and upload
                uploadPhotoToFirebase(bytes, commandId)
            }
        }, backgroundHandler)

        try {
            cameraManager.openCamera(frontCameraId, object : CameraDevice.StateCallback() {
                override fun onOpened(camera: CameraDevice) {
                    cameraDevice = camera
                    try {
                        val captureRequestBuilder =
                            camera.createCaptureRequest(CameraDevice.TEMPLATE_STILL_CAPTURE)
                        captureRequestBuilder.addTarget(imageReader.surface)
                        captureRequestBuilder.set(
                            CaptureRequest.CONTROL_MODE,
                            CaptureRequest.CONTROL_MODE_AUTO
                        )

                        @Suppress("DEPRECATION")
                        camera.createCaptureSession(
                            listOf<android.view.Surface>(imageReader.surface),
                            object : CameraCaptureSession.StateCallback() {
                                override fun onConfigured(session: CameraCaptureSession) {
                                    try {
                                        session.capture(
                                            captureRequestBuilder.build(),
                                            object : CameraCaptureSession.CaptureCallback() {},
                                            backgroundHandler
                                        )
                                    } catch (e: Exception) {
                                        Log.e(TAG, "Capture failed", e)
                                        updateCommandStatus(commandId, "failed",
                                            mapOf("error" to "Capture failed: ${e.message}"))
                                    }
                                }

                                override fun onConfigureFailed(session: CameraCaptureSession) {
                                    updateCommandStatus(commandId, "failed",
                                        mapOf("error" to "Camera session configuration failed"))
                                    releaseCamera()
                                }
                            },
                            backgroundHandler
                        )
                    } catch (e: Exception) {
                        Log.e(TAG, "Camera capture setup failed", e)
                        updateCommandStatus(commandId, "failed",
                            mapOf("error" to "Camera setup failed: ${e.message}"))
                        releaseCamera()
                    }
                }

                override fun onDisconnected(camera: CameraDevice) {
                    camera.close()
                    cameraDevice = null
                }

                override fun onError(camera: CameraDevice, error: Int) {
                    camera.close()
                    cameraDevice = null
                    updateCommandStatus(commandId, "failed",
                        mapOf("error" to "Camera error: $error"))
                }
            }, backgroundHandler)
        } catch (e: SecurityException) {
            updateCommandStatus(commandId, "failed",
                mapOf("error" to "Camera permission not granted"))
        }
    }

    private fun uploadPhotoToFirebase(imageBytes: ByteArray, commandId: String) {
        val timestamp = SimpleDateFormat("yyyyMMdd_HHmmss", Locale.getDefault()).format(Date())
        val fileName = "remote_photos/${deviceId}/photo_$timestamp.jpg"
        val storageRef = storage.reference.child(fileName)

        storageRef.putBytes(imageBytes)
            .addOnSuccessListener { taskSnapshot ->
                storageRef.downloadUrl.addOnSuccessListener { uri ->
                    val photoData = hashMapOf(
                        "fileUrl" to uri.toString(),
                        "source" to "camera",
                        "capturedAt" to com.google.firebase.Timestamp.now(),
                        "cameraType" to "front",
                        "deviceId" to deviceId
                    )

                    // Save to remote_photos collection
                    firestore.collection("devices")
                        .document(deviceId!!)
                        .collection("remotePhotos")
                        .add(photoData)

                    updateCommandStatus(commandId, "completed",
                        mapOf("fileUrl" to uri.toString(), "message" to "Photo captured"))
                    releaseCamera()
                }
            }
            .addOnFailureListener { e ->
                updateCommandStatus(commandId, "failed",
                    mapOf("error" to "Upload failed: ${e.message}"))
                releaseCamera()
            }
    }

    // ═══════════════════════════════════════════
    // RECORD AUDIO (MediaRecorder)
    // ═══════════════════════════════════════════

    private fun executeRecordAudio(commandId: String, durationSeconds: Int) {
        val timestamp = SimpleDateFormat("yyyyMMdd_HHmmss", Locale.getDefault()).format(Date())
        val audioFile = File(cacheDir, "audio_$timestamp.m4a")

        try {
            mediaRecorder = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
                MediaRecorder(this)
            } else {
                @Suppress("DEPRECATION")
                MediaRecorder()
            }

            mediaRecorder?.apply {
                setAudioSource(MediaRecorder.AudioSource.MIC)
                setOutputFormat(MediaRecorder.OutputFormat.MPEG_4)
                setAudioEncoder(MediaRecorder.AudioEncoder.AAC)
                setAudioSamplingRate(44100)
                setAudioEncodingBitRate(128000)
                setOutputFile(audioFile.absolutePath)
                setMaxDuration(durationSeconds * 1000)
                prepare()
                start()
            }

            Log.d(TAG, "Audio recording started for ${durationSeconds}s")

            // Stop recording after duration
            Handler(Looper.getMainLooper()).postDelayed(Runnable {
                try {
                    mediaRecorder?.stop()
                    releaseRecorder()

                    // Upload to Firebase Storage
                    uploadAudioToFirebase(audioFile, commandId, durationSeconds)
                } catch (e: Exception) {
                    Log.e(TAG, "Error stopping audio recording", e)
                    updateCommandStatus(commandId, "failed",
                        mapOf("error" to "Recording stop failed: ${e.message}"))
                    releaseRecorder()
                }
            }, (durationSeconds * 1000).toLong())

        } catch (e: Exception) {
            Log.e(TAG, "Audio recording failed", e)
            updateCommandStatus(commandId, "failed",
                mapOf("error" to "Recording failed: ${e.message}"))
            releaseRecorder()
        }
    }

    private fun uploadAudioToFirebase(audioFile: File, commandId: String, durationSeconds: Int) {
        val timestamp = SimpleDateFormat("yyyyMMdd_HHmmss", Locale.getDefault()).format(Date())
        val fileName = "audio_recordings/${deviceId}/audio_$timestamp.m4a"
        val storageRef = storage.reference.child(fileName)
        val fileUri = Uri.fromFile(audioFile)

        storageRef.putFile(fileUri)
            .addOnSuccessListener { taskSnapshot ->
                storageRef.downloadUrl.addOnSuccessListener { uri ->
                    val audioData = hashMapOf(
                        "fileUrl" to uri.toString(),
                        "source" to "ambient",
                        "startedAt" to com.google.firebase.Timestamp.now(),
                        "duration" to durationSeconds,
                        "fileSize" to audioFile.length(),
                        "deviceId" to deviceId
                    )

                    firestore.collection("devices")
                        .document(deviceId!!)
                        .collection("audioRecordings")
                        .add(audioData)

                    updateCommandStatus(commandId, "completed",
                        mapOf("fileUrl" to uri.toString(), "message" to "Audio recorded"))

                    // Clean up temp file
                    audioFile.delete()
                }
            }
            .addOnFailureListener { e ->
                updateCommandStatus(commandId, "failed",
                    mapOf("error" to "Audio upload failed: ${e.message}"))
                audioFile.delete()
            }
    }

    // ═══════════════════════════════════════════
    // HELPERS
    // ═══════════════════════════════════════════

    private fun updateCommandStatus(
        commandId: String,
        status: String,
        result: Map<String, Any>? = null
    ) {
        val updates = hashMapOf<String, Any>(
            "status" to status,
            "executedAt" to com.google.firebase.Timestamp.now()
        )
        if (result != null) {
            updates["result"] = result
        }

        firestore.collection("devices")
            .document(deviceId!!)
            .collection("commands")
            .document(commandId)
            .update(updates)
            .addOnFailureListener { e ->
                Log.e(TAG, "Failed to update command status", e)
            }
    }

    private fun releaseCamera() {
        cameraDevice?.close()
        cameraDevice = null
    }

    private fun releaseRecorder() {
        try {
            mediaRecorder?.release()
        } catch (e: Exception) {
            // Ignore
        }
        mediaRecorder = null
    }
}
