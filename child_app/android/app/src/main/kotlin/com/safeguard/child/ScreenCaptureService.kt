package com.safeguard.child

import android.app.Activity
import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.Service
import android.content.Context
import android.content.Intent
import android.graphics.Bitmap
import android.graphics.PixelFormat
import android.hardware.display.DisplayManager
import android.hardware.display.VirtualDisplay
import android.media.ImageReader
import android.media.projection.MediaProjection
import android.media.projection.MediaProjectionManager
import android.os.Build
import android.os.Handler
import android.os.IBinder
import android.os.Looper
import android.util.DisplayMetrics
import android.util.Log
import android.view.WindowManager
import androidx.core.app.NotificationCompat
import com.google.firebase.Timestamp
import com.google.firebase.firestore.FirebaseFirestore
import com.google.firebase.storage.FirebaseStorage
import java.io.ByteArrayOutputStream
import java.text.SimpleDateFormat
import java.util.Date
import java.util.Locale
import java.util.Timer
import java.util.TimerTask
import java.io.File

/**
 * Screen Capture Service
 * ======================
 * Captures periodic screenshots using MediaProjection API.
 */
class ScreenCaptureService : Service() {

    companion object {
        private const val TAG = "ScreenCaptureService"
        private const val CAPTURE_INTERVAL_MS = 30000L // 30 seconds
        private const val NOTIFICATION_ID = 1002
        private const val CHANNEL_ID = "screen_capture_channel"

        var resultCode: Int = Activity.RESULT_CANCELED
        var resultData: Intent? = null
        var isRunning = false
    }

    private var mediaProjection: MediaProjection? = null
    private var virtualDisplay: VirtualDisplay? = null
    private var imageReader: ImageReader? = null
    private var captureTimer: Timer? = null
    private val firestore = FirebaseFirestore.getInstance()
    private val storage = FirebaseStorage.getInstance()
    private var deviceId: String? = null

    private var screenWidth = 720
    private var screenHeight = 1280
    private var screenDensity = 1

    override fun onBind(intent: Intent?): IBinder? = null

    override fun onCreate() {
        super.onCreate()
        isRunning = true
        createNotificationChannel()
        startForeground(NOTIFICATION_ID, createNotification())

        val prefs = getSharedPreferences("FlutterSharedPreferences", Context.MODE_PRIVATE)
        deviceId = prefs.getString("flutter.device_id", null)

        val wm = getSystemService(Context.WINDOW_SERVICE) as WindowManager
        val metrics = DisplayMetrics()
        @Suppress("DEPRECATION")
        wm.defaultDisplay.getMetrics(metrics)
        screenWidth = metrics.widthPixels / 2
        screenHeight = metrics.heightPixels / 2
        screenDensity = metrics.densityDpi
    }

    private fun createNotificationChannel() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val serviceChannel = NotificationChannel(
                CHANNEL_ID,
                "Screen Capture Service",
                NotificationManager.IMPORTANCE_LOW
            )
            val manager = getSystemService(NotificationManager::class.java)
            manager.createNotificationChannel(serviceChannel)
        }
    }

    private fun createNotification(): Notification {
        return NotificationCompat.Builder(this, CHANNEL_ID)
            .setContentTitle("Screen Monitoring Active")
            .setContentText("Capturing screen for safety")
            .setSmallIcon(android.R.drawable.ic_menu_camera)
            .setPriority(NotificationCompat.PRIORITY_LOW)
            .build()
    }

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        if (resultCode == Activity.RESULT_CANCELED || resultData == null) {
            Log.e(TAG, "No MediaProjection permission granted")
            stopSelf()
            return START_NOT_STICKY
        }

        startMediaProjection()
        return START_STICKY
    }

    private fun startMediaProjection() {
        try {
            val projectionManager =
                getSystemService(Context.MEDIA_PROJECTION_SERVICE) as MediaProjectionManager

            mediaProjection = projectionManager.getMediaProjection(resultCode, resultData!!)

            val callback = object : MediaProjection.Callback() {
                override fun onStop() {
                    Log.d(TAG, "MediaProjection stopped")
                    stopCapture()
                }
            }
            mediaProjection?.registerCallback(callback, Handler(Looper.getMainLooper()))

            imageReader = ImageReader.newInstance(
                screenWidth,
                screenHeight,
                PixelFormat.RGBA_8888,
                2
            )

            virtualDisplay = mediaProjection?.createVirtualDisplay(
                "ScreenCapture",
                screenWidth,
                screenHeight,
                screenDensity,
                DisplayManager.VIRTUAL_DISPLAY_FLAG_AUTO_MIRROR,
                imageReader?.surface,
                null,
                null
            )

            startPeriodicCapture()

            Log.d(TAG, "Screen capture started successfully")

        } catch (e: Exception) {
            Log.e(TAG, "Failed to start media projection", e)
            stopSelf()
        }
    }

    private fun startPeriodicCapture() {
        captureTimer = Timer()
        val task = object : TimerTask() {
            override fun run() {
                captureScreen()
            }
        }
        captureTimer?.scheduleAtFixedRate(task, 2000L, CAPTURE_INTERVAL_MS)
    }

    private fun captureScreen() {
        try {
            val image = imageReader?.acquireLatestImage() ?: return
            val planes = image.planes
            val buffer = planes[0].buffer
            val pixelStride = planes[0].pixelStride
            val rowStride = planes[0].rowStride
            val rowPadding = rowStride - pixelStride * screenWidth

            val bitmap = Bitmap.createBitmap(
                screenWidth + rowPadding / pixelStride,
                screenHeight,
                Bitmap.Config.ARGB_8888
            )
            bitmap.copyPixelsFromBuffer(buffer)
            image.close()

            val croppedBitmap = Bitmap.createBitmap(bitmap, 0, 0, screenWidth, screenHeight)
            if (croppedBitmap != bitmap) {
                bitmap.recycle()
            }

            val outputStream = ByteArrayOutputStream()
            croppedBitmap.compress(Bitmap.CompressFormat.JPEG, 60, outputStream)
            croppedBitmap.recycle()

            val imageBytes = outputStream.toByteArray()
            uploadScreenshot(imageBytes)

        } catch (e: Exception) {
            Log.e(TAG, "Screen capture failed", e)
        }
    }

    private fun uploadScreenshot(imageBytes: ByteArray) {
        if (deviceId == null) return

        val timestamp = SimpleDateFormat("yyyyMMdd_HHmmss", Locale.getDefault()).format(Date())
        val fileName = "screen_captures/${deviceId}/screenshot_$timestamp.jpg"
        val storageRef = storage.reference.child(fileName)

        storageRef.putBytes(imageBytes)
            .addOnSuccessListener {
                storageRef.downloadUrl.addOnSuccessListener { uri ->
                    val data = hashMapOf(
                        "fileUrl" to uri.toString(),
                        "thumbnailUrl" to uri.toString(),
                        "type" to "screenshot",
                        "timestamp" to Timestamp.now(),
                        "deviceId" to deviceId,
                        "appName" to "Screen Capture",
                        "duration" to 0,
                        "fileSize" to imageBytes.size
                    )

                    firestore.collection("devices")
                        .document(deviceId!!)
                        .collection("screenRecordings")
                        .add(data)
                        .addOnSuccessListener {
                            Log.d(TAG, "Screenshot uploaded and saved")
                        }
                }
            }
            .addOnFailureListener { e ->
                Log.e(TAG, "Screenshot upload failed", e)
            }
    }

    private fun stopCapture() {
        captureTimer?.cancel()
        captureTimer = null
        virtualDisplay?.release()
        virtualDisplay = null
        imageReader?.close()
        imageReader = null
        mediaProjection?.stop()
        mediaProjection = null
        isRunning = false
    }

    override fun onDestroy() {
        stopCapture()
        super.onDestroy()
    }
}

import android.app.Activity
import android.app.Service
import android.content.Context
import android.content.Intent
import android.graphics.Bitmap
import android.graphics.PixelFormat
import android.hardware.display.DisplayManager
import android.hardware.display.VirtualDisplay
import android.media.ImageReader
import android.media.projection.MediaProjection
import android.media.projection.MediaProjectionManager
import android.os.Build
import android.os.Handler
import android.os.IBinder
import android.os.Looper
import android.util.DisplayMetrics
import android.util.Log
import android.view.WindowManager
import com.google.firebase.Timestamp
import com.google.firebase.firestore.FirebaseFirestore
import com.google.firebase.storage.FirebaseStorage
import java.io.ByteArrayOutputStream
import java.text.SimpleDateFormat
import java.util.Date
import java.util.Locale
import java.util.Timer
import java.util.TimerTask

/**
 * Screen Capture Service
 * ======================
 * Captures periodic screenshots using MediaProjection API.
 * This provides a simplified screen "streaming" experience
 * by capturing screenshots at configurable intervals and
 * uploading them to Firebase Storage.
 *
 * Requirements:
 * - MediaProjection permission (user consent via system dialog)
 * - Result code and data from the consent dialog must be passed
 *   to this service via startActivityForResult flow
 */
class ScreenCaptureService : Service() {

    companion object {
        private const val TAG = "ScreenCaptureService"
        private const val CAPTURE_INTERVAL_MS = 30000L // 30 seconds
        private const val NOTIFICATION_ID = 1001
        private const val CHANNEL_ID = "screen_capture_channel"

        var resultCode: Int = Activity.RESULT_CANCELED
        var resultData: Intent? = null
        var isRunning = false
    }

    private var mediaProjection: MediaProjection? = null
    private var virtualDisplay: VirtualDisplay? = null
    private var imageReader: ImageReader? = null
    private var captureTimer: Timer? = null
    private val firestore = FirebaseFirestore.getInstance()
    private val storage = FirebaseStorage.getInstance()
    private var deviceId: String? = null

    private var screenWidth = 720
    private var screenHeight = 1280
    private var screenDensity = 1

    override fun onBind(intent: Intent?): IBinder? = null

    override fun onCreate() {
        super.onCreate()
        isRunning = true

        // Flutter's shared_preferences plugin stores in FlutterSharedPreferences with flutter. prefix
        val prefs = getSharedPreferences("FlutterSharedPreferences", Context.MODE_PRIVATE)
        deviceId = prefs.getString("flutter.device_id", null)

        // Get screen metrics
        val wm = getSystemService(Context.WINDOW_SERVICE) as WindowManager
        val metrics = DisplayMetrics()
        @Suppress("DEPRECATION")
        wm.defaultDisplay.getMetrics(metrics)
        screenWidth = metrics.widthPixels / 2  // Half resolution for smaller file size
        screenHeight = metrics.heightPixels / 2
        screenDensity = metrics.densityDpi
    }

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        if (resultCode == Activity.RESULT_CANCELED || resultData == null) {
            Log.e(TAG, "No MediaProjection permission granted")
            stopSelf()
            return START_NOT_STICKY
        }

        startMediaProjection()
        return START_STICKY
    }

    private fun startMediaProjection() {
        try {
            val projectionManager =
                getSystemService(Context.MEDIA_PROJECTION_SERVICE) as MediaProjectionManager

            mediaProjection = projectionManager.getMediaProjection(resultCode, resultData!!)

            // Register callback for projection stop
            val callback = object : MediaProjection.Callback() {
                override fun onStop() {
                    Log.d(TAG, "MediaProjection stopped")
                    stopCapture()
                }
            }
            mediaProjection?.registerCallback(callback, Handler(Looper.getMainLooper()))

            // Set up ImageReader for screenshots
            imageReader = ImageReader.newInstance(
                screenWidth,
                screenHeight,
                PixelFormat.RGBA_8888,
                2
            )

            // Create virtual display
            virtualDisplay = mediaProjection?.createVirtualDisplay(
                "ScreenCapture",
                screenWidth,
                screenHeight,
                screenDensity,
                DisplayManager.VIRTUAL_DISPLAY_FLAG_AUTO_MIRROR,
                imageReader?.surface,
                null,
                null
            )

            // Start periodic capture
            startPeriodicCapture()

            Log.d(TAG, "Screen capture started successfully")

        } catch (e: Exception) {
            Log.e(TAG, "Failed to start media projection", e)
            stopSelf()
        }
    }

    private fun startPeriodicCapture() {
        captureTimer = Timer()
        val task = object : TimerTask() {
            override fun run() {
                captureScreen()
            }
        }
        captureTimer?.scheduleAtFixedRate(task, 5000L, CAPTURE_INTERVAL_MS) // Initial delay of 5 seconds
    }

    private fun captureScreen() {
        try {
            val image = imageReader?.acquireLatestImage() ?: return
            val planes = image.planes
            val buffer = planes[0].buffer
            val pixelStride = planes[0].pixelStride
            val rowStride = planes[0].rowStride
            val rowPadding = rowStride - pixelStride * screenWidth

            // Create bitmap from image
            val bitmap = Bitmap.createBitmap(
                screenWidth + rowPadding / pixelStride,
                screenHeight,
                Bitmap.Config.ARGB_8888
            )
            bitmap.copyPixelsFromBuffer(buffer)
            image.close()

            // Crop to actual screen size (remove padding)
            val croppedBitmap = Bitmap.createBitmap(bitmap, 0, 0, screenWidth, screenHeight)
            if (croppedBitmap != bitmap) {
                bitmap.recycle()
            }

            // Compress to JPEG
            val outputStream = ByteArrayOutputStream()
            croppedBitmap.compress(Bitmap.CompressFormat.JPEG, 60, outputStream)
            croppedBitmap.recycle()

            val imageBytes = outputStream.toByteArray()

            // Upload to Firebase
            uploadScreenshot(imageBytes)

        } catch (e: Exception) {
            Log.e(TAG, "Screen capture failed", e)
        }
    }

    private fun uploadScreenshot(imageBytes: ByteArray) {
        if (deviceId == null) return

        val timestamp = SimpleDateFormat("yyyyMMdd_HHmmss", Locale.getDefault()).format(Date())
        val fileName = "screen_captures/${deviceId}/screenshot_$timestamp.jpg"
        val storageRef = storage.reference.child(fileName)

        storageRef.putBytes(imageBytes)
            .addOnSuccessListener { taskSnapshot ->
                storageRef.downloadUrl.addOnSuccessListener { uri ->
                    // Save metadata to Firestore
                    val data = hashMapOf(
                        "fileUrl" to uri.toString(),
                        "thumbnailUrl" to uri.toString(),
                        "type" to "screenshot",
                        "timestamp" to Timestamp.now(),
                        "deviceId" to deviceId,
                        "appName" to "Screen Capture",
                        "duration" to 0,
                        "fileSize" to imageBytes.size
                    )

                    firestore.collection("devices")
                        .document(deviceId!!)
                        .collection("screenRecordings")
                        .add(data)
                        .addOnSuccessListener {
                            Log.d(TAG, "Screenshot uploaded and saved")
                        }
                }
            }
            .addOnFailureListener { e ->
                Log.e(TAG, "Screenshot upload failed", e)
            }
    }

    private fun stopCapture() {
        captureTimer?.cancel()
        captureTimer = null
        virtualDisplay?.release()
        virtualDisplay = null
        imageReader?.close()
        imageReader = null
        mediaProjection?.stop()
        mediaProjection = null
        isRunning = false
    }

    override fun onDestroy() {
        stopCapture()
        super.onDestroy()
    }
}
