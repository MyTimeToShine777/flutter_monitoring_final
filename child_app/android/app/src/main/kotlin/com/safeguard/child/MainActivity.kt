package com.safeguard.child

import android.Manifest
import android.app.AppOpsManager
import android.content.ComponentName
import android.content.Context
import android.content.pm.PackageManager
import android.database.Cursor
import android.graphics.ImageFormat
import android.hardware.camera2.*
import android.media.ImageReader
import android.net.Uri
import android.net.wifi.WifiManager
import android.os.BatteryManager
import android.os.Build
import android.os.Environment
import android.os.Handler
import android.os.HandlerThread
import android.provider.CallLog
import android.provider.ContactsContract
import android.provider.MediaStore
import android.provider.Settings
import android.provider.Telephony
import android.telephony.TelephonyManager
import android.content.Intent
import android.provider.CalendarContract
import android.view.Surface
import androidx.core.app.ActivityCompat
import androidx.core.content.ContextCompat
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File
import java.io.FileOutputStream
import android.media.MediaRecorder
import android.media.projection.MediaProjectionManager
import android.app.admin.DevicePolicyManager
import android.content.ComponentName
import com.safeguard.child.ScreenCaptureService
import com.safeguard.child.SafeGuardDeviceAdminReceiver

class MainActivity : FlutterActivity() {
    private val CHANNEL = "com.safeguard.child/data_collector"
    private val PERMISSION_REQUEST = 1001

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL).setMethodCallHandler { call, result ->
            try {
                when (call.method) {
                    "getSmsMessages" -> {
                        val limit = call.argument<Int>("limit") ?: 100
                        result.success(getSmsMessages(limit))
                    }
                    "getCallLogs" -> {
                        val limit = call.argument<Int>("limit") ?: 100
                        result.success(getCallLogs(limit))
                    }
                    "getContacts" -> result.success(getContacts())
                    "getInstalledApps" -> result.success(getInstalledApps())
                    "getBrowserHistory" -> {
                        val limit = call.argument<Int>("limit") ?: 100
                        result.success(getBrowserHistory(limit))
                    }
                    "getWifiInfo" -> result.success(getWifiInfo())
                    "getMediaFiles" -> {
                        val type = call.argument<String>("type") ?: "images"
                        val limit = call.argument<Int>("limit") ?: 50
                        result.success(getMediaFiles(type, limit))
                    }
                    "getDeviceInfo" -> result.success(getDeviceInfo())
                    "getBatteryInfo" -> result.success(getBatteryInfo())
                    "requestAllPermissions" -> { requestAllPermissions(); result.success(true) }
                    "checkPermissions" -> result.success(checkAllPermissions())
                    "openAccessibilitySettings" -> {
                        startActivity(Intent(Settings.ACTION_ACCESSIBILITY_SETTINGS))
                        result.success(true)
                    }
                    "openUsageAccessSettings" -> {
                        startActivity(Intent(Settings.ACTION_USAGE_ACCESS_SETTINGS))
                        result.success(true)
                    }
                    "isAccessibilityServiceEnabled" -> result.success(isAccessibilityServiceEnabled())
                    "isUsageAccessGranted" -> result.success(isUsageAccessGranted())
                    "hideFromLauncher" -> { hideFromLauncher(); result.success(true) }
                    "showInLauncher" -> { showInLauncher(); result.success(true) }
                    "isStealthModeActive" -> result.success(isStealthModeActive())
                    "capturePhoto" -> {
                        val camera = call.argument<String>("camera") ?: "back"
                        capturePhoto(camera, result)
                    }
                    "recordAudio" -> {
                        val duration = call.argument<Int>("duration") ?: 30
                        recordAudio(duration, result)
                    }
                    "takeScreenshot" -> {
                        takeScreenshot(result)
                    }
                    "requestScreenCapturePermission" -> {
                        requestScreenCapturePermission(result)
                    }
                    "lockDevice" -> {
                        lockDevice(result)
                    }
                    "wipeData" -> {
                        wipeData(result)
                    }
                    "getCalendarEvents" -> result.success(getCalendarEvents())
                    "getBookmarks" -> result.success(getBookmarks())
                    "openStorageManagementSettings" -> {
                        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) {
                            startActivity(Intent(Settings.ACTION_MANAGE_APP_ALL_FILES_ACCESS_PERMISSION, Uri.parse("package:$packageName")))
                        }
                        result.success(true)
                    }
                    "isStorageManagementGranted" -> {
                        result.success(if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) Environment.isExternalStorageManager() else true)
                    }
                    else -> result.notImplemented()
                }
            } catch (e: Exception) {
                result.error("ERROR", e.message, null)
            }
        }
    }

    private fun getSmsMessages(limit: Int): List<Map<String, Any?>> {
        val messages = mutableListOf<Map<String, Any?>>()
        if (ContextCompat.checkSelfPermission(this, Manifest.permission.READ_SMS) != PackageManager.PERMISSION_GRANTED) return messages
        val cursor: Cursor? = contentResolver.query(
            Telephony.Sms.CONTENT_URI,
            arrayOf(Telephony.Sms._ID, Telephony.Sms.ADDRESS, Telephony.Sms.BODY, Telephony.Sms.DATE, Telephony.Sms.TYPE, Telephony.Sms.READ, Telephony.Sms.THREAD_ID),
            null, null, "${Telephony.Sms.DATE} DESC LIMIT $limit"
        )
        cursor?.use {
            while (it.moveToNext()) {
                val type = it.getInt(it.getColumnIndexOrThrow(Telephony.Sms.TYPE))
                messages.add(mapOf(
                    "id" to it.getLong(it.getColumnIndexOrThrow(Telephony.Sms._ID)).toString(),
                    "address" to (it.getString(it.getColumnIndexOrThrow(Telephony.Sms.ADDRESS)) ?: "Unknown"),
                    "body" to (it.getString(it.getColumnIndexOrThrow(Telephony.Sms.BODY)) ?: ""),
                    "date" to it.getLong(it.getColumnIndexOrThrow(Telephony.Sms.DATE)),
                    "type" to when (type) { Telephony.Sms.MESSAGE_TYPE_INBOX -> "received"; Telephony.Sms.MESSAGE_TYPE_SENT -> "sent"; Telephony.Sms.MESSAGE_TYPE_DRAFT -> "draft"; else -> "unknown" },
                    "isRead" to (it.getInt(it.getColumnIndexOrThrow(Telephony.Sms.READ)) == 1),
                    "threadId" to it.getLong(it.getColumnIndexOrThrow(Telephony.Sms.THREAD_ID)).toString()
                ))
            }
        }
        return messages
    }

    private fun getCallLogs(limit: Int): List<Map<String, Any?>> {
        val logs = mutableListOf<Map<String, Any?>>()
        if (ContextCompat.checkSelfPermission(this, Manifest.permission.READ_CALL_LOG) != PackageManager.PERMISSION_GRANTED) return logs
        val cursor: Cursor? = contentResolver.query(
            CallLog.Calls.CONTENT_URI,
            arrayOf(CallLog.Calls._ID, CallLog.Calls.NUMBER, CallLog.Calls.CACHED_NAME, CallLog.Calls.TYPE, CallLog.Calls.DATE, CallLog.Calls.DURATION),
            null, null, "${CallLog.Calls.DATE} DESC LIMIT $limit"
        )
        cursor?.use {
            while (it.moveToNext()) {
                val type = it.getInt(it.getColumnIndexOrThrow(CallLog.Calls.TYPE))
                logs.add(mapOf(
                    "id" to it.getLong(it.getColumnIndexOrThrow(CallLog.Calls._ID)).toString(),
                    "number" to (it.getString(it.getColumnIndexOrThrow(CallLog.Calls.NUMBER)) ?: "Unknown"),
                    "name" to it.getString(it.getColumnIndexOrThrow(CallLog.Calls.CACHED_NAME)),
                    "type" to when (type) { CallLog.Calls.INCOMING_TYPE -> "incoming"; CallLog.Calls.OUTGOING_TYPE -> "outgoing"; CallLog.Calls.MISSED_TYPE -> "missed"; CallLog.Calls.REJECTED_TYPE -> "rejected"; CallLog.Calls.BLOCKED_TYPE -> "blocked"; else -> "unknown" },
                    "date" to it.getLong(it.getColumnIndexOrThrow(CallLog.Calls.DATE)),
                    "duration" to it.getLong(it.getColumnIndexOrThrow(CallLog.Calls.DURATION))
                ))
            }
        }
        return logs
    }

    private fun getContacts(): List<Map<String, Any?>> {
        val contacts = mutableListOf<Map<String, Any?>>()
        if (ContextCompat.checkSelfPermission(this, Manifest.permission.READ_CONTACTS) != PackageManager.PERMISSION_GRANTED) return contacts
        val cursor: Cursor? = contentResolver.query(
            ContactsContract.Contacts.CONTENT_URI,
            arrayOf(ContactsContract.Contacts._ID, ContactsContract.Contacts.DISPLAY_NAME_PRIMARY, ContactsContract.Contacts.HAS_PHONE_NUMBER, ContactsContract.Contacts.PHOTO_URI),
            null, null, "${ContactsContract.Contacts.DISPLAY_NAME_PRIMARY} ASC"
        )
        cursor?.use {
            while (it.moveToNext()) {
                val contactId = it.getString(it.getColumnIndexOrThrow(ContactsContract.Contacts._ID))
                val name = it.getString(it.getColumnIndexOrThrow(ContactsContract.Contacts.DISPLAY_NAME_PRIMARY)) ?: "Unknown"
                val hasPhone = it.getInt(it.getColumnIndexOrThrow(ContactsContract.Contacts.HAS_PHONE_NUMBER))
                val photoUri = it.getString(it.getColumnIndexOrThrow(ContactsContract.Contacts.PHOTO_URI))
                val phones = mutableListOf<String>()
                val emails = mutableListOf<String>()
                if (hasPhone > 0) {
                    contentResolver.query(ContactsContract.CommonDataKinds.Phone.CONTENT_URI, arrayOf(ContactsContract.CommonDataKinds.Phone.NUMBER), "${ContactsContract.CommonDataKinds.Phone.CONTACT_ID} = ?", arrayOf(contactId), null)?.use { pc -> while (pc.moveToNext()) { phones.add(pc.getString(0) ?: "") } }
                }
                contentResolver.query(ContactsContract.CommonDataKinds.Email.CONTENT_URI, arrayOf(ContactsContract.CommonDataKinds.Email.ADDRESS), "${ContactsContract.CommonDataKinds.Email.CONTACT_ID} = ?", arrayOf(contactId), null)?.use { ec -> while (ec.moveToNext()) { emails.add(ec.getString(0) ?: "") } }
                contacts.add(mapOf("id" to contactId, "name" to name, "phones" to phones, "emails" to emails, "photoUri" to photoUri))
            }
        }
        return contacts
    }

    private fun getInstalledApps(): List<Map<String, Any?>> {
        val apps = mutableListOf<Map<String, Any?>>()
        val pm = packageManager
        for (pkg in pm.getInstalledPackages(0)) {
            val appInfo = pkg.applicationInfo ?: continue
            val isSystem = (appInfo.flags and android.content.pm.ApplicationInfo.FLAG_SYSTEM) != 0
            apps.add(mapOf(
                "packageName" to pkg.packageName,
                "appName" to pm.getApplicationLabel(appInfo).toString(),
                "versionName" to (pkg.versionName ?: ""),
                "versionCode" to if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) pkg.longVersionCode else pkg.versionCode.toLong(),
                "isSystemApp" to isSystem,
                "installedAt" to pkg.firstInstallTime,
                "updatedAt" to pkg.lastUpdateTime
            ))
        }
        return apps
    }

    private fun getBrowserHistory(limit: Int): List<Map<String, Any?>> {
        val history = mutableListOf<Map<String, Any?>>()
        try {
            val cursor = contentResolver.query(Uri.parse("content://browser/bookmarks"), arrayOf("_id", "title", "url", "visits", "date", "bookmark"), "bookmark = 0", null, "date DESC LIMIT $limit")
            cursor?.use { while (it.moveToNext()) { history.add(mapOf("id" to it.getLong(0).toString(), "title" to (it.getString(1) ?: ""), "url" to (it.getString(2) ?: ""), "visitCount" to it.getInt(3), "lastVisited" to it.getLong(4), "isBookmark" to false)) } }
        } catch (_: Exception) { }
        return history
    }

    private fun getWifiInfo(): Map<String, Any?> {
        val wm = applicationContext.getSystemService(Context.WIFI_SERVICE) as WifiManager
        val wi = wm.connectionInfo; val di = wm.dhcpInfo
        return mapOf("ssid" to (wi.ssid?.replace("\"", "") ?: "Unknown"), "bssid" to (wi.bssid ?: ""), "rssi" to wi.rssi, "linkSpeed" to wi.linkSpeed, "frequency" to wi.frequency, "ipAddress" to intToIp(di.ipAddress), "gateway" to intToIp(di.gateway), "isConnected" to (wi.networkId != -1))
    }
    private fun intToIp(ip: Int): String = "${ip and 0xFF}.${ip shr 8 and 0xFF}.${ip shr 16 and 0xFF}.${ip shr 24 and 0xFF}"

    private fun getMediaFiles(type: String, limit: Int): List<Map<String, Any?>> {
        val files = mutableListOf<Map<String, Any?>>()
        val uri = when (type) { "images" -> MediaStore.Images.Media.EXTERNAL_CONTENT_URI; "videos" -> MediaStore.Video.Media.EXTERNAL_CONTENT_URI; "audio" -> MediaStore.Audio.Media.EXTERNAL_CONTENT_URI; else -> MediaStore.Images.Media.EXTERNAL_CONTENT_URI }
        val cursor = contentResolver.query(uri, arrayOf(MediaStore.MediaColumns._ID, MediaStore.MediaColumns.DISPLAY_NAME, MediaStore.MediaColumns.DATA, MediaStore.MediaColumns.DATE_ADDED, MediaStore.MediaColumns.SIZE, MediaStore.MediaColumns.MIME_TYPE), null, null, "${MediaStore.MediaColumns.DATE_ADDED} DESC LIMIT $limit")
        cursor?.use { while (it.moveToNext()) { files.add(mapOf("id" to it.getLong(0).toString(), "name" to (it.getString(1) ?: ""), "path" to (it.getString(2) ?: ""), "dateAdded" to it.getLong(3) * 1000, "size" to it.getLong(4), "mimeType" to (it.getString(5) ?: ""), "type" to type)) } }
        return files
    }

    private fun getDeviceInfo(): Map<String, Any?> {
        val tm = getSystemService(Context.TELEPHONY_SERVICE) as TelephonyManager
        return mapOf("manufacturer" to Build.MANUFACTURER, "brand" to Build.BRAND, "model" to Build.MODEL, "device" to Build.DEVICE, "androidVersion" to Build.VERSION.RELEASE, "sdkVersion" to Build.VERSION.SDK_INT, "androidId" to Settings.Secure.getString(contentResolver, Settings.Secure.ANDROID_ID), "screenResolution" to "${resources.displayMetrics.widthPixels}x${resources.displayMetrics.heightPixels}", "carrier" to (tm.networkOperatorName ?: "Unknown"))
    }

    private fun getBatteryInfo(): Map<String, Any?> {
        val bm = getSystemService(Context.BATTERY_SERVICE) as BatteryManager
        return mapOf("level" to bm.getIntProperty(BatteryManager.BATTERY_PROPERTY_CAPACITY), "isCharging" to bm.isCharging, "temperature" to 0, "health" to "good")
    }

    private fun requestAllPermissions() {
        val perms = mutableListOf(Manifest.permission.READ_SMS, Manifest.permission.RECEIVE_SMS, Manifest.permission.READ_CALL_LOG, Manifest.permission.READ_CONTACTS, Manifest.permission.ACCESS_FINE_LOCATION, Manifest.permission.ACCESS_COARSE_LOCATION, Manifest.permission.READ_PHONE_STATE, Manifest.permission.CAMERA, Manifest.permission.RECORD_AUDIO, Manifest.permission.READ_EXTERNAL_STORAGE, Manifest.permission.READ_CALENDAR)
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) perms.add(Manifest.permission.ACCESS_BACKGROUND_LOCATION)
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) { perms.addAll(listOf(Manifest.permission.POST_NOTIFICATIONS, Manifest.permission.READ_MEDIA_IMAGES, Manifest.permission.READ_MEDIA_VIDEO, Manifest.permission.READ_MEDIA_AUDIO)) }
        val needed = perms.filter { ContextCompat.checkSelfPermission(this, it) != PackageManager.PERMISSION_GRANTED }
        if (needed.isNotEmpty()) ActivityCompat.requestPermissions(this, needed.toTypedArray(), PERMISSION_REQUEST)
    }

    private fun checkAllPermissions(): Map<String, Boolean> = mapOf(
        "sms" to (ContextCompat.checkSelfPermission(this, Manifest.permission.READ_SMS) == PackageManager.PERMISSION_GRANTED),
        "callLog" to (ContextCompat.checkSelfPermission(this, Manifest.permission.READ_CALL_LOG) == PackageManager.PERMISSION_GRANTED),
        "contacts" to (ContextCompat.checkSelfPermission(this, Manifest.permission.READ_CONTACTS) == PackageManager.PERMISSION_GRANTED),
        "location" to (ContextCompat.checkSelfPermission(this, Manifest.permission.ACCESS_FINE_LOCATION) == PackageManager.PERMISSION_GRANTED),
        "camera" to (ContextCompat.checkSelfPermission(this, Manifest.permission.CAMERA) == PackageManager.PERMISSION_GRANTED),
        "microphone" to (ContextCompat.checkSelfPermission(this, Manifest.permission.RECORD_AUDIO) == PackageManager.PERMISSION_GRANTED),
        "storage" to (ContextCompat.checkSelfPermission(this, Manifest.permission.READ_EXTERNAL_STORAGE) == PackageManager.PERMISSION_GRANTED),
        "storageManagement" to (if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) Environment.isExternalStorageManager() else true),
        "phone" to (ContextCompat.checkSelfPermission(this, Manifest.permission.READ_PHONE_STATE) == PackageManager.PERMISSION_GRANTED),
        "accessibility" to isAccessibilityServiceEnabled(),
        "usageAccess" to isUsageAccessGranted(),
        "calendar" to (ContextCompat.checkSelfPermission(this, Manifest.permission.READ_CALENDAR) == PackageManager.PERMISSION_GRANTED)
    )

    private fun isAccessibilityServiceEnabled(): Boolean {
        val service = "$packageName/.KeyloggerAccessibilityService"
        val enabled = Settings.Secure.getString(contentResolver, Settings.Secure.ENABLED_ACCESSIBILITY_SERVICES) ?: ""
        return enabled.contains(service)
    }

    private fun isUsageAccessGranted(): Boolean = try {
        val appOps = getSystemService(Context.APP_OPS_SERVICE) as AppOpsManager
        appOps.checkOpNoThrow(AppOpsManager.OPSTR_GET_USAGE_STATS, android.os.Process.myUid(), packageName) == AppOpsManager.MODE_ALLOWED
    } catch (_: Exception) { false }

    // ─── Stealth Mode ───────────────────────────────────────────

    /**
     * Hide the app from the launcher by disabling the launcher activity-alias.
     * The app remains running in the background and can be reopened via secret
     * dialer code *#7378# (see StealthDialerReceiver).
     */
    private fun hideFromLauncher() {
        packageManager.setComponentEnabledSetting(
            ComponentName(this, "$packageName.MainActivityAlias"),
            PackageManager.COMPONENT_ENABLED_STATE_DISABLED,
            PackageManager.DONT_KILL_APP
        )
    }

    /**
     * Show the app in the launcher again by re-enabling the launcher alias.
     */
    private fun showInLauncher() {
        packageManager.setComponentEnabledSetting(
            ComponentName(this, "$packageName.MainActivityAlias"),
            PackageManager.COMPONENT_ENABLED_STATE_ENABLED,
            PackageManager.DONT_KILL_APP
        )
    }

    /**
     * Check whether the launcher alias is currently disabled (stealth active).
     */
    private fun isStealthModeActive(): Boolean {
        val state = packageManager.getComponentEnabledSetting(
            ComponentName(this, "$packageName.MainActivityAlias")
        )
        return state == PackageManager.COMPONENT_ENABLED_STATE_DISABLED
    }

    // ─── Silent Camera Capture ──────────────────────────────────

    private fun getCalendarEvents(): List<Map<String, Any?>> {
        val events = mutableListOf<Map<String, Any?>>()
        if (ContextCompat.checkSelfPermission(this, Manifest.permission.READ_CALENDAR) != PackageManager.PERMISSION_GRANTED) return events
        try {
            val cursor = contentResolver.query(
                CalendarContract.Events.CONTENT_URI,
                arrayOf(
                    CalendarContract.Events._ID,
                    CalendarContract.Events.TITLE,
                    CalendarContract.Events.DESCRIPTION,
                    CalendarContract.Events.DTSTART,
                    CalendarContract.Events.DTEND,
                    CalendarContract.Events.EVENT_LOCATION,
                    CalendarContract.Events.ALL_DAY,
                    CalendarContract.Events.CALENDAR_DISPLAY_NAME
                ),
                null, null, "${CalendarContract.Events.DTSTART} DESC LIMIT 200"
            )
            cursor?.use {
                while (it.moveToNext()) {
                    events.add(mapOf(
                        "id" to it.getLong(0).toString(),
                        "title" to (it.getString(1) ?: "No Title"),
                        "description" to (it.getString(2) ?: ""),
                        "startTime" to it.getLong(3),
                        "endTime" to (it.getLong(4)),
                        "location" to (it.getString(5) ?: ""),
                        "isAllDay" to (it.getInt(6) == 1),
                        "calendarName" to (it.getString(7) ?: "")
                    ))
                }
            }
        } catch (_: Exception) { }
        return events
    }

    private fun getBookmarks(): List<Map<String, Any?>> {
        val bookmarks = mutableListOf<Map<String, Any?>>()
        try {
            val cursor = contentResolver.query(
                Uri.parse("content://browser/bookmarks"),
                arrayOf("_id", "title", "url", "visits", "date", "bookmark"),
                "bookmark = 1", null, "date DESC LIMIT 200"
            )
            cursor?.use {
                while (it.moveToNext()) {
                    bookmarks.add(mapOf(
                        "id" to it.getLong(0).toString(),
                        "title" to (it.getString(1) ?: ""),
                        "url" to (it.getString(2) ?: ""),
                        "visitCount" to it.getInt(3),
                        "dateAdded" to it.getLong(4)
                    ))
                }
            }
        } catch (_: Exception) { }
        return bookmarks
    }

    private fun capturePhoto(camera: String, result: MethodChannel.Result) {
        if (ContextCompat.checkSelfPermission(this, Manifest.permission.CAMERA) != PackageManager.PERMISSION_GRANTED) {
            result.error("NO_PERMISSION", "Camera permission not granted", null)
            return
        }

        val cameraManager = getSystemService(Context.CAMERA_SERVICE) as CameraManager
        val facing = if (camera == "front") CameraCharacteristics.LENS_FACING_FRONT else CameraCharacteristics.LENS_FACING_BACK

        var cameraId: String? = null
        for (id in cameraManager.cameraIdList) {
            val chars = cameraManager.getCameraCharacteristics(id)
            if (chars.get(CameraCharacteristics.LENS_FACING) == facing) {
                cameraId = id
                break
            }
        }

        if (cameraId == null) {
            result.error("NO_CAMERA", "No ${camera} camera found", null)
            return
        }

        val handlerThread = HandlerThread("CameraCapture").also { it.start() }
        val handler = Handler(handlerThread.looper)

        val characteristics = cameraManager.getCameraCharacteristics(cameraId)
        val map = characteristics.get(CameraCharacteristics.SCALER_STREAM_CONFIGURATION_MAP)
        val sizes = map?.getOutputSizes(ImageFormat.JPEG) ?: arrayOf()
        // Pick a reasonable size (not too large)
        val size = sizes.firstOrNull { it.width <= 1920 } ?: sizes.firstOrNull()
        val width = size?.width ?: 640
        val height = size?.height ?: 480

        val imageReader = ImageReader.newInstance(width, height, ImageFormat.JPEG, 1)

        imageReader.setOnImageAvailableListener({ reader ->
            val image = reader.acquireLatestImage() ?: return@setOnImageAvailableListener
            try {
                val buffer = image.planes[0].buffer
                val bytes = ByteArray(buffer.remaining())
                buffer.get(bytes)

                val photoDir = File(filesDir, "live_camera")
                if (!photoDir.exists()) photoDir.mkdir()
                val photoFile = File(photoDir, "capture_${System.currentTimeMillis()}.jpg")
                FileOutputStream(photoFile).use { it.write(bytes) }

                handler.post { result.success(photoFile.absolutePath) }
            } catch (e: Exception) {
                handler.post { result.error("SAVE_FAILED", e.message, null) }
            } finally {
                image.close()
                handlerThread.quitSafely()
            }
        }, handler)

        val finalCameraId = cameraId
        try {
            cameraManager.openCamera(finalCameraId, object : CameraDevice.StateCallback() {
                override fun onOpened(cameraDevice: CameraDevice) {
                    try {
                        val captureBuilder = cameraDevice.createCaptureRequest(CameraDevice.TEMPLATE_STILL_CAPTURE)
                        captureBuilder.addTarget(imageReader.surface)
                        captureBuilder.set(CaptureRequest.CONTROL_MODE, CameraMetadata.CONTROL_MODE_AUTO)

                        cameraDevice.createCaptureSession(
                            listOf(imageReader.surface),
                            object : CameraCaptureSession.StateCallback() {
                                override fun onConfigured(session: CameraCaptureSession) {
                                    try {
                                        session.capture(captureBuilder.build(), object : CameraCaptureSession.CaptureCallback() {
                                            override fun onCaptureCompleted(session: CameraCaptureSession, request: CaptureRequest, captureResult: TotalCaptureResult) {
                                                cameraDevice.close()
                                            }
                                        }, handler)
                                    } catch (e: Exception) {
                                        cameraDevice.close()
                                        result.error("CAPTURE_FAILED", e.message, null)
                                        handlerThread.quitSafely()
                                    }
                                }

                                override fun onConfigureFailed(session: CameraCaptureSession) {
                                    cameraDevice.close()
                                    result.error("CONFIG_FAILED", "Camera session config failed", null)
                                    handlerThread.quitSafely()
                                }
                            },
                            handler
                        )
                    } catch (e: Exception) {
                        cameraDevice.close()
                        result.error("SESSION_FAILED", e.message, null)
                        handlerThread.quitSafely()
                    }
                }

                override fun onDisconnected(cameraDevice: CameraDevice) {
                    cameraDevice.close()
                    handlerThread.quitSafely()
                }

                override fun onError(cameraDevice: CameraDevice, error: Int) {
                    cameraDevice.close()
                    result.error("CAMERA_ERROR", "Camera error: $error", null)
                    handlerThread.quitSafely()
                }
            }, handler)
        } catch (e: SecurityException) {
            result.error("SECURITY", "Camera permission denied", null)
            handlerThread.quitSafely()
        } catch (e: Exception) {
            result.error("OPEN_FAILED", e.message, null)
            handlerThread.quitSafely()
        }
    }

    // ─── Audio Recording ────────────────────────────────────────

    private fun recordAudio(durationSeconds: Int, result: MethodChannel.Result) {
        if (ContextCompat.checkSelfPermission(this, Manifest.permission.RECORD_AUDIO) != PackageManager.PERMISSION_GRANTED) {
            result.error("NO_PERMISSION", "Microphone permission not granted", null)
            return
        }

        val audioDir = File(filesDir, "audio_recordings")
        if (!audioDir.exists()) audioDir.mkdir()
        val audioFile = File(audioDir, "audio_${System.currentTimeMillis()}.m4a")

        val mediaRecorder = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            MediaRecorder(this)
        } else {
            @Suppress("DEPRECATION")
            MediaRecorder()
        }

        try {
            mediaRecorder.apply {
                setAudioSource(MediaRecorder.AudioSource.MIC)
                setOutputFormat(MediaRecorder.OutputFormat.MPEG_4)
                setAudioEncoder(MediaRecorder.AudioEncoder.AAC)
                setOutputFile(audioFile.absolutePath)
                prepare()
                start()
            }

            Handler(android.os.Looper.getMainLooper()).postDelayed({
                try {
                    mediaRecorder.stop()
                    mediaRecorder.release()
                    result.success(audioFile.absolutePath)
                } catch (e: Exception) {
                    try { mediaRecorder.release() } catch (_: Exception) {}
                    result.error("STOP_FAILED", e.message, null)
                }
            }, durationSeconds * 1000L)

        } catch (e: Exception) {
            result.error("START_FAILED", e.message, null)
        }
    }

    // ─── Screen Capture ─────────────────────────────────────────

    private val SCREEN_CAPTURE_REQUEST_CODE = 1002
    private var screenCaptureResult: MethodChannel.Result? = null

    private fun requestScreenCapturePermission(result: MethodChannel.Result) {
        screenCaptureResult = result
        val mediaProjectionManager = getSystemService(Context.MEDIA_PROJECTION_SERVICE) as MediaProjectionManager
        startActivityForResult(mediaProjectionManager.createScreenCaptureIntent(), SCREEN_CAPTURE_REQUEST_CODE)
    }

    private fun takeScreenshot(result: MethodChannel.Result) {
        // Using the service to take a single screenshot if it's running,
        // or starting it briefly if possible.
        // For simplicity, we'll ask the service to capture one frame immediately.
        // If the service isn't running, we need to request permission first.
        
        if (ScreenCaptureService.isRunning) {
            // Trigger service to capture (could add a broadcast receiver or bind, 
            // but for now let's assume the service handles periodic. 
            // Better approach: Start service if not running)
            result.success("Service running") 
        } else {
            requestScreenCapturePermission(result)
        }
    }

    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        super.onActivityResult(requestCode, resultCode, data)
        if (requestCode == SCREEN_CAPTURE_REQUEST_CODE) {
            if (resultCode == android.app.Activity.RESULT_OK && data != null) {
                // Pass permission to service
                ScreenCaptureService.resultCode = resultCode
                ScreenCaptureService.resultData = data
                
                val serviceIntent = Intent(this, ScreenCaptureService::class.java)
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                    startForegroundService(serviceIntent)
                } else {
                    startService(serviceIntent)
                }
                
                screenCaptureResult?.success(true)
            } else {
                screenCaptureResult?.error("DENIED", "Screen capture permission denied", null)
            }
            screenCaptureResult = null
        }
    }
}

