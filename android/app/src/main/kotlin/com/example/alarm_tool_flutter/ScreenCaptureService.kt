package com.example.alarm_tool_flutter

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
import android.os.Handler
import android.os.IBinder
import android.os.Looper
import android.util.Log
import androidx.core.app.NotificationCompat
import com.google.mlkit.vision.common.InputImage
import com.google.mlkit.vision.text.TextRecognition
import com.google.mlkit.vision.text.TextRecognizer
import com.google.mlkit.vision.text.latin.TextRecognizerOptions
import io.flutter.plugin.common.MethodChannel

class ScreenCaptureService : Service() {

    private var mediaProjection: MediaProjection? = null
    private var imageReader: ImageReader? = null
    private var virtualDisplay: VirtualDisplay? = null
    private val handler = Handler(Looper.getMainLooper())
    private lateinit var textRecognizer: TextRecognizer
    private var alarmMode: String = "both"
    private var lastAlarmTime: Long = 0L
    private var isDetectionActive = true

    companion object {
        private const val TAG = "ScreenCaptureService"
        private const val NOTIFICATION_CHANNEL_ID = "screen_capture_service"
        private const val FOREGROUND_NOTIFICATION_ID = 1
        private const val DEBOUNCE_MS = 10_000L

        private var flutterChannel: MethodChannel? = null
        private var currentAlarmMode: String = "both"

        fun setFlutterChannel(channel: MethodChannel) {
            flutterChannel = channel
        }

        fun setAlarmMode(mode: String) {
            currentAlarmMode = mode
        }
    }

    override fun onCreate() {
        super.onCreate()
        textRecognizer = TextRecognition.getClient(TextRecognizerOptions.DEFAULT_OPTIONS)
        createServiceNotificationChannel()
    }

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        val resultCode = intent?.getIntExtra("resultCode", android.app.Activity.RESULT_CANCELED)
            ?: android.app.Activity.RESULT_CANCELED
        val data = intent?.getParcelableExtra<Intent>("data")
        alarmMode = intent?.getStringExtra("alarmMode") ?: currentAlarmMode

        startForeground(FOREGROUND_NOTIFICATION_ID, buildForegroundNotification())

        if (data != null && resultCode == android.app.Activity.RESULT_OK) {
            val projectionManager =
                getSystemService(Context.MEDIA_PROJECTION_SERVICE) as MediaProjectionManager
            mediaProjection = projectionManager.getMediaProjection(resultCode, data)
            isDetectionActive = true
            startCapturing()
        } else {
            stopSelf()
        }

        return START_NOT_STICKY
    }

    private fun startCapturing() {
        val metrics = resources.displayMetrics
        val width = metrics.widthPixels
        val height = metrics.heightPixels
        val density = metrics.densityDpi

        imageReader = ImageReader.newInstance(width, height, PixelFormat.RGBA_8888, 2)

        virtualDisplay = mediaProjection?.createVirtualDisplay(
            "AionCaptureDisplay",
            width, height, density,
            DisplayManager.VIRTUAL_DISPLAY_FLAG_AUTO_MIRROR,
            imageReader!!.surface,
            null, null
        )

        scheduleNextAnalysis()
    }

    private val analysisRunnable = object : Runnable {
        override fun run() {
            if (isDetectionActive) {
                analyzeFrame()
                handler.postDelayed(this, 2000)
            }
        }
    }

    private fun scheduleNextAnalysis() {
        handler.postDelayed(analysisRunnable, 2000)
    }

    private fun analyzeFrame() {
        val reader = imageReader ?: return
        val image = try {
            reader.acquireLatestImage()
        } catch (e: Exception) {
            Log.w(TAG, "Failed to acquire image: ${e.message}")
            return
        } ?: return

        val bitmap = imageToBitmap(image)
        image.close()

        val inputImage = InputImage.fromBitmap(bitmap, 0)
        textRecognizer.process(inputImage)
            .addOnSuccessListener { visionText ->
                val text = visionText.text
                if (containsCaptchaText(text)) {
                    val now = System.currentTimeMillis()
                    if (isDetectionActive && (now - lastAlarmTime) > DEBOUNCE_MS) {
                        lastAlarmTime = now
                        isDetectionActive = false
                        triggerAlarm()
                        notifyFlutter()
                    }
                }
            }
            .addOnFailureListener { e ->
                Log.w(TAG, "Text recognition failed: ${e.message}")
            }
    }

    private fun containsCaptchaText(text: String): Boolean {
        val lower = text.lowercase()
        return lower.contains("daeva verification") ||
                lower.contains("enter the text you see") ||
                lower.contains("chance(s) remaining")
    }

    private fun imageToBitmap(image: android.media.Image): Bitmap {
        val planes = image.planes
        val buffer = planes[0].buffer
        val pixelStride = planes[0].pixelStride
        val rowStride = planes[0].rowStride
        val rowPadding = rowStride - pixelStride * image.width

        val bitmap = Bitmap.createBitmap(
            image.width + rowPadding / pixelStride,
            image.height,
            Bitmap.Config.ARGB_8888
        )
        bitmap.copyPixelsFromBuffer(buffer)
        return bitmap
    }

    private fun triggerAlarm() {
        val alarm = CaptchaAlarm(this)
        alarm.trigger(alarmMode)
    }

    private fun notifyFlutter() {
        val mainHandler = Handler(Looper.getMainLooper())
        mainHandler.post {
            flutterChannel?.invokeMethod("onCaptchaDetected", mapOf("detected" to true))
        }
    }

    override fun onDestroy() {
        handler.removeCallbacks(analysisRunnable)
        virtualDisplay?.release()
        virtualDisplay = null
        mediaProjection?.stop()
        mediaProjection = null
        imageReader?.close()
        imageReader = null
        textRecognizer.close()
        super.onDestroy()
    }

    override fun onBind(intent: Intent?): IBinder? = null

    private fun createServiceNotificationChannel() {
        val channel = NotificationChannel(
            NOTIFICATION_CHANNEL_ID,
            "Screen Capture Service",
            NotificationManager.IMPORTANCE_LOW
        )
        val manager = getSystemService(NotificationManager::class.java)
        manager.createNotificationChannel(channel)
    }

    private fun buildForegroundNotification(): Notification {
        return NotificationCompat.Builder(this, NOTIFICATION_CHANNEL_ID)
            .setSmallIcon(R.drawable.ic_alert)
            .setContentTitle("Aion Watcher Running")
            .setContentText("Monitoring screen for captcha...")
            .setOngoing(true)
            .setPriority(NotificationCompat.PRIORITY_LOW)
            .build()
    }
}
