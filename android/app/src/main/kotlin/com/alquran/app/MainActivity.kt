package com.alquran.app

import android.Manifest
import android.app.Activity
import android.app.AlarmManager
import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.database.Cursor
import android.hardware.Sensor
import android.hardware.SensorEvent
import android.hardware.SensorEventListener
import android.hardware.SensorManager
import android.net.Uri
import android.app.NotificationManager
import android.os.Build
import android.os.PowerManager
import android.provider.Settings
import android.content.ContentValues
import android.os.Environment
import android.provider.MediaStore
import android.provider.OpenableColumns
import android.view.KeyEvent
import android.speech.RecognizerIntent
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodChannel
import java.io.File
import java.io.FileOutputStream
import androidx.core.content.FileProvider

class MainActivity : FlutterActivity() {
    private val COMPASS_CHANNEL = "com.alquran.app/compass"
    private val UTILS_CHANNEL = "com.alquran.app/utils"
    private val NOTIF_CHANNEL = "com.alquran.app/notifications"
    private val WIDGET_CHANNEL = "com.alquran.app/widget"

    private val PICK_MP3_REQUEST = 2026
    private val VOICE_SEARCH_REQUEST = 2027
    private var pendingPickResult: MethodChannel.Result? = null
    private var pendingVoiceResult: MethodChannel.Result? = null

    override fun dispatchKeyEvent(event: KeyEvent): Boolean {
        if (event.action == KeyEvent.ACTION_DOWN && AzanPlayerManager.isPlaying()) {
            AzanPlayerManager.stopAndDismissNotification(this)
            return true
        }
        return super.dispatchKeyEvent(event)
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        EventChannel(flutterEngine.dartExecutor.binaryMessenger, COMPASS_CHANNEL)
            .setStreamHandler(CompassStreamHandler(this))

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, UTILS_CHANNEL)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "openUrl" -> {
                        val url = call.argument<String>("url")
                        if (url != null) {
                            try {
                                val intent = Intent(Intent.ACTION_VIEW, Uri.parse(url))
                                intent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                                startActivity(intent)
                                result.success(true)
                            } catch (e: Exception) {
                                result.error("OPEN_URL_ERROR", e.message, null)
                            }
                        } else {
                            result.error("INVALID_URL", "URL is null", null)
                        }
                    }
                    "isIgnoringBatteryOptimizations" -> {
                        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
                            val pm = getSystemService(Context.POWER_SERVICE) as PowerManager
                            result.success(pm.isIgnoringBatteryOptimizations(packageName))
                        } else {
                            result.success(true)
                        }
                    }
                    "requestIgnoreBatteryOptimizations" -> {
                        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
                            try {
                                val intent = Intent(Settings.ACTION_REQUEST_IGNORE_BATTERY_OPTIMIZATIONS).apply {
                                    data = Uri.parse("package:$packageName")
                                }
                                startActivity(intent)
                                result.success(true)
                            } catch (_: Exception) {
                                try {
                                    startActivity(Intent(Settings.ACTION_IGNORE_BATTERY_OPTIMIZATION_SETTINGS))
                                    result.success(true)
                                } catch (e: Exception) {
                                    result.error("BATTERY_SETTINGS_ERROR", e.message, null)
                                }
                            }
                        } else {
                            result.success(true)
                        }
                    }
                    "getCacheDir" -> {
                        result.success(cacheDir.absolutePath)
                    }
                    "getFilesDir" -> {
                        result.success(filesDir.absolutePath)
                    }
                    "installApk" -> {
                        val path = call.argument<String>("path")
                        if (path != null) {
                            try {
                                val file = File(path)
                                val uri = FileProvider.getUriForFile(
                                    this,
                                    "${applicationContext.packageName}.fileprovider",
                                    file
                                )
                                val intent = Intent(Intent.ACTION_VIEW).apply {
                                    setDataAndType(uri, "application/vnd.android.package-archive")
                                    addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                                    addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
                                }
                                startActivity(intent)
                                result.success(true)
                            } catch (e: Exception) {
                                result.error("INSTALL_ERROR", e.message, null)
                            }
                        } else {
                            result.error("INVALID_PATH", "APK path is null", null)
                        }
                    }
                    "saveAzanBytes" -> {
                        val key = call.argument<String>("key")
                        val bytes = call.argument<ByteArray>("bytes")
                        if (key != null && bytes != null) {
                            try {
                                val outFile = File(filesDir, "azan_$key.mp3")
                                FileOutputStream(outFile).use { it.write(bytes) }
                                result.success(outFile.absolutePath)
                            } catch (e: Exception) {
                                result.error("SAVE_ERROR", e.message, null)
                            }
                        } else {
                            result.error("INVALID_ARGS", "Missing key or bytes", null)
                        }
                    }
                    "shareImageBytes" -> {
                        val bytes = call.argument<ByteArray>("bytes")
                        val text = call.argument<String>("text") ?: ""
                        if (bytes != null) {
                            try {
                                val outFile = File(cacheDir, "ayah_quote_share.png")
                                FileOutputStream(outFile).use { it.write(bytes) }
                                val uri = FileProvider.getUriForFile(
                                    this,
                                    "${applicationContext.packageName}.fileprovider",
                                    outFile
                                )
                                val shareIntent = Intent(Intent.ACTION_SEND).apply {
                                    type = "image/png"
                                    putExtra(Intent.EXTRA_STREAM, uri)
                                    if (text.isNotEmpty()) putExtra(Intent.EXTRA_TEXT, text)
                                    addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
                                }
                                startActivity(Intent.createChooser(shareIntent, "Share Ayah"))
                                result.success(true)
                            } catch (e: Exception) {
                                result.error("SHARE_ERROR", e.message, null)
                            }
                        } else {
                            result.error("INVALID_ARGS", "Missing image bytes", null)
                        }
                    }
                    "saveImageToGallery" -> {
                        val bytes = call.argument<ByteArray>("bytes")
                        val fileName = call.argument<String>("fileName") ?: "AlQuran_${System.currentTimeMillis()}.png"
                        if (bytes != null) {
                            try {
                                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
                                    val values = ContentValues().apply {
                                        put(MediaStore.Images.Media.DISPLAY_NAME, fileName)
                                        put(MediaStore.Images.Media.MIME_TYPE, "image/png")
                                        put(MediaStore.Images.Media.RELATIVE_PATH, Environment.DIRECTORY_PICTURES + "/AlQuran")
                                    }
                                    val uri = contentResolver.insert(MediaStore.Images.Media.EXTERNAL_CONTENT_URI, values)
                                    if (uri != null) {
                                        contentResolver.openOutputStream(uri)?.use { it.write(bytes) }
                                        result.success(true)
                                    } else {
                                        result.error("GALLERY_ERROR", "Could not create MediaStore entry", null)
                                    }
                                } else {
                                    @Suppress("DEPRECATION")
                                    val dir = File(Environment.getExternalStoragePublicDirectory(Environment.DIRECTORY_PICTURES), "AlQuran")
                                    if (!dir.exists()) dir.mkdirs()
                                    val file = File(dir, fileName)
                                    FileOutputStream(file).use { it.write(bytes) }
                                    result.success(true)
                                }
                            } catch (e: Exception) {
                                result.error("GALLERY_ERROR", e.message, null)
                            }
                        } else {
                            result.error("INVALID_ARGS", "Missing image bytes", null)
                        }
                    }
                    "startVoiceSearch" -> {
                        val lang = call.argument<String>("lang") ?: "bn-BD"
                        val prompt = call.argument<String>("prompt") ?: "Speak now..."
                        pendingVoiceResult = result
                        val intent = Intent(RecognizerIntent.ACTION_RECOGNIZE_SPEECH).apply {
                            putExtra(RecognizerIntent.EXTRA_LANGUAGE_MODEL, RecognizerIntent.LANGUAGE_MODEL_FREE_FORM)
                            putExtra(RecognizerIntent.EXTRA_LANGUAGE, lang)
                            putExtra(RecognizerIntent.EXTRA_PROMPT, prompt)
                        }
                        try {
                            startActivityForResult(intent, VOICE_SEARCH_REQUEST)
                        } catch (e: Exception) {
                            pendingVoiceResult = null
                            result.error("VOICE_UNAVAILABLE", e.message, null)
                        }
                    }
                    "pickCustomMp3" -> {
                        pendingPickResult = result
                        val intent = Intent(Intent.ACTION_OPEN_DOCUMENT).apply {
                            addCategory(Intent.CATEGORY_OPENABLE)
                            type = "audio/mpeg"
                            putExtra(Intent.EXTRA_MIME_TYPES, arrayOf("audio/mpeg", "audio/mp3"))
                        }
                        try {
                            startActivityForResult(intent, PICK_MP3_REQUEST)
                        } catch (e: Exception) {
                            pendingPickResult = null
                            result.error("PICK_ERROR", e.message, null)
                        }
                    }
                    else -> result.notImplemented()
                }
            }

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, NOTIF_CHANNEL)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "requestPermission" -> {
                        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
                            if (checkSelfPermission(Manifest.permission.POST_NOTIFICATIONS) != PackageManager.PERMISSION_GRANTED) {
                                requestPermissions(arrayOf(Manifest.permission.POST_NOTIFICATIONS), 101)
                            }
                        }
                        result.success(true)
                    }
                    "schedulePrayer" -> {
                        val id = call.argument<Int>("id") ?: 1001
                        val title = call.argument<String>("title") ?: "Prayer Time"
                        val body = call.argument<String>("body") ?: ""
                        val triggerAtMillis = call.argument<Long>("triggerAtMillis") ?: 0L
                        val azanKey = call.argument<String>("azanKey") ?: "default"
                        val customPath = call.argument<String>("customPath")
                        val stopLabel = call.argument<String>("stopLabel") ?: "Stop Azan"
                        scheduleAlarm(id, title, body, triggerAtMillis, azanKey, customPath, stopLabel)
                        result.success(true)
                    }
                    "testNotification" -> {
                        val title = call.argument<String>("title") ?: "Test Azan Notification"
                        val body = call.argument<String>("body") ?: "Azan notification test is working."
                        val azanKey = call.argument<String>("azanKey") ?: "default"
                        val customPath = call.argument<String>("customPath")
                        val stopLabel = call.argument<String>("stopLabel") ?: "Stop Azan"
                        val intent = Intent(this, PrayerAlarmReceiver::class.java).apply {
                            putExtra("id", 9999)
                            putExtra("title", title)
                            putExtra("body", body)
                            putExtra("azanKey", azanKey)
                            putExtra("customPath", customPath)
                            putExtra("stopLabel", stopLabel)
                        }
                        sendBroadcast(intent)
                        result.success(true)
                    }
                    "stopAzan" -> {
                        AzanPlayerManager.stop()
                        result.success(true)
                    }
                    "hasDndPermission" -> {
                        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
                            val nm = getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
                            result.success(nm.isNotificationPolicyAccessGranted)
                        } else {
                            result.success(true)
                        }
                    }
                    "requestDndPermission" -> {
                        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
                            try {
                                val intent = Intent(Settings.ACTION_NOTIFICATION_POLICY_ACCESS_SETTINGS)
                                startActivity(intent)
                                result.success(true)
                            } catch (e: Exception) {
                                result.error("DND_ERROR", e.message, null)
                            }
                        } else {
                            result.success(true)
                        }
                    }
                    "scheduleAutoSilent" -> {
                        val id = call.argument<Int>("id") ?: 401
                        val startMillis = call.argument<Long>("startMillis") ?: 0L
                        val durationMinutes = call.argument<Int>("durationMinutes") ?: 15
                        AlarmStore.saveAndScheduleAutoSilent(this, id, startMillis, durationMinutes)
                        result.success(true)
                    }
                    "cancelAutoSilent" -> {
                        val id = call.argument<Int>("id") ?: 401
                        AlarmStore.cancelAutoSilent(this, id)
                        result.success(true)
                    }
                    "cancelPrayer" -> {
                        val id = call.argument<Int>("id") ?: 1001
                        cancelAlarm(id)
                        result.success(true)
                    }
                    else -> result.notImplemented()
                }
            }

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, WIDGET_CHANNEL)
            .setMethodCallHandler { call, result ->
                if (call.method == "updateWidget") {
                    val prefs = getSharedPreferences(PrayerWidgetProvider.PREFS_NAME, Context.MODE_PRIVATE)
                    prefs.edit()
                        .putBoolean("isEn", call.argument<Boolean>("isEn") ?: false)
                        .putString("hijri", call.argument<String>("hijri") ?: "")
                        .putString("sunrise", call.argument<String>("sunrise") ?: "--:--")
                        .putString("fajrStr", call.argument<String>("fajrStr") ?: "--:--")
                        .putString("dhuhrStr", call.argument<String>("dhuhrStr") ?: "--:--")
                        .putString("asrStr", call.argument<String>("asrStr") ?: "--:--")
                        .putString("maghribStr", call.argument<String>("maghribStr") ?: "--:--")
                        .putString("ishaStr", call.argument<String>("ishaStr") ?: "--:--")
                        .putLong("fajrMs", call.argument<Long>("fajrMs") ?: 0L)
                        .putLong("dhuhrMs", call.argument<Long>("dhuhrMs") ?: 0L)
                        .putLong("asrMs", call.argument<Long>("asrMs") ?: 0L)
                        .putLong("maghribMs", call.argument<Long>("maghribMs") ?: 0L)
                        .putLong("ishaMs", call.argument<Long>("ishaMs") ?: 0L)
                        .apply()
                    PrayerWidgetProvider.updateAllWidgets(this)
                    result.success(true)
                } else {
                    result.notImplemented()
                }
            }
    }

    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        super.onActivityResult(requestCode, resultCode, data)
        if (requestCode == VOICE_SEARCH_REQUEST) {
            val callback = pendingVoiceResult
            pendingVoiceResult = null
            if (resultCode == Activity.RESULT_OK && data != null) {
                val matches = data.getStringArrayListExtra(RecognizerIntent.EXTRA_RESULTS)
                callback?.success(if (!matches.isNullOrEmpty()) matches[0] else null)
            } else {
                callback?.success(null)
            }
        }
        if (requestCode == PICK_MP3_REQUEST) {
            val callback = pendingPickResult
            pendingPickResult = null
            if (resultCode == Activity.RESULT_OK && data?.data != null) {
                val uri = data.data!!
                try {
                    val displayName = getFileNameFromUri(uri) ?: "custom_azan.mp3"
                    val outFile = File(filesDir, "custom_azan.mp3")
                    contentResolver.openInputStream(uri)?.use { input ->
                        FileOutputStream(outFile).use { output ->
                            input.copyTo(output)
                        }
                    }
                    callback?.success(
                        mapOf(
                            "path" to outFile.absolutePath,
                            "name" to displayName
                        )
                    )
                } catch (e: Exception) {
                    callback?.error("COPY_ERROR", e.message, null)
                }
            } else {
                callback?.success(null)
            }
        }
    }

    private fun getFileNameFromUri(uri: Uri): String? {
        var name: String? = null
        val cursor: Cursor? = contentResolver.query(uri, null, null, null, null)
        cursor?.use {
            if (it.moveToFirst()) {
                val idx = it.getColumnIndex(OpenableColumns.DISPLAY_NAME)
                if (idx >= 0) name = it.getString(idx)
            }
        }
        return name
    }

    private fun scheduleAlarm(
        id: Int,
        title: String,
        body: String,
        triggerAtMillis: Long,
        azanKey: String,
        customPath: String?,
        stopLabel: String
    ) {
        AlarmStore.saveAndSchedulePrayer(
            this,
            id,
            title,
            body,
            triggerAtMillis,
            azanKey,
            customPath,
            stopLabel
        )
    }

    private fun cancelAlarm(id: Int) {
        AlarmStore.cancelPrayer(this, id)
    }
}

class CompassStreamHandler(private val context: Context) :
    EventChannel.StreamHandler, SensorEventListener {

    private var sensorManager: SensorManager? = null
    private var eventSink: EventChannel.EventSink? = null
    private var rotationSensor: Sensor? = null
    private var accelSensor: Sensor? = null
    private var magnetSensor: Sensor? = null

    private val gravity = FloatArray(3)
    private val geomagnetic = FloatArray(3)
    private var hasGravity = false
    private var hasGeomagnetic = false
    private var lastAzimuth = 0.0

    override fun onListen(arguments: Any?, events: EventChannel.EventSink?) {
        eventSink = events
        sensorManager = context.getSystemService(Context.SENSOR_SERVICE) as SensorManager
        rotationSensor = sensorManager?.getDefaultSensor(Sensor.TYPE_ROTATION_VECTOR)

        if (rotationSensor != null) {
            sensorManager?.registerListener(this, rotationSensor, SensorManager.SENSOR_DELAY_UI)
        } else {
            accelSensor = sensorManager?.getDefaultSensor(Sensor.TYPE_ACCELEROMETER)
            magnetSensor = sensorManager?.getDefaultSensor(Sensor.TYPE_MAGNETIC_FIELD)
            if (accelSensor != null && magnetSensor != null) {
                sensorManager?.registerListener(this, accelSensor, SensorManager.SENSOR_DELAY_UI)
                sensorManager?.registerListener(this, magnetSensor, SensorManager.SENSOR_DELAY_UI)
            } else {
                eventSink?.error("NO_SENSOR", "Magnetic compass sensor not available", null)
            }
        }
    }

    override fun onCancel(arguments: Any?) {
        sensorManager?.unregisterListener(this)
        eventSink = null
    }

    override fun onSensorChanged(event: SensorEvent?) {
        if (event == null || eventSink == null) return

        val rotationMatrix = FloatArray(9)
        val orientation = FloatArray(3)
        var computed = false

        if (event.sensor.type == Sensor.TYPE_ROTATION_VECTOR) {
            SensorManager.getRotationMatrixFromVector(rotationMatrix, event.values)
            SensorManager.getOrientation(rotationMatrix, orientation)
            computed = true
        } else if (event.sensor.type == Sensor.TYPE_ACCELEROMETER) {
            System.arraycopy(event.values, 0, gravity, 0, 3)
            hasGravity = true
        } else if (event.sensor.type == Sensor.TYPE_MAGNETIC_FIELD) {
            System.arraycopy(event.values, 0, geomagnetic, 0, 3)
            hasGeomagnetic = true
        }

        if (!computed && hasGravity && hasGeomagnetic) {
            if (SensorManager.getRotationMatrix(rotationMatrix, null, gravity, geomagnetic)) {
                SensorManager.getOrientation(rotationMatrix, orientation)
                computed = true
            }
        }

        if (computed) {
            var azimuth = Math.toDegrees(orientation[0].toDouble())
            azimuth = (azimuth + 360.0) % 360.0
            val diff = ((azimuth - lastAzimuth + 540.0) % 360.0) - 180.0
            lastAzimuth = (lastAzimuth + diff * 0.25 + 360.0) % 360.0
            eventSink?.success(lastAzimuth)
        }
    }

    override fun onAccuracyChanged(sensor: Sensor?, accuracy: Int) {}
}
