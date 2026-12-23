package com.zervx.easyride.driver

import android.Manifest
import android.app.NotificationChannel
import android.app.NotificationManager
import android.content.Intent
import android.content.pm.PackageManager
import android.media.AudioManager
import android.media.ToneGenerator
import android.os.Build
import android.os.Handler
import android.os.Looper
import android.util.Log
import android.view.WindowManager
import com.zervx.easyride.driver.face.bridge.FaceCaptureChannel
import com.zervx.easyride.driver.plate.PlateTextChannel
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

private const val BACKGROUND_SERVICE_CLASS =
    "id.flutter.flutter_background_service.BackgroundService"
private const val BACKGROUND_SERVICE_PREFERENCES = "id.flutter.background_service"
private const val BACKGROUND_SERVICE_MANUALLY_STOPPED = "is_manually_stopped"
private const val DRIVER_INSTALL_PREFERENCES = "easyride_driver_install"
private const val LAST_SEEN_INSTALL_TIME = "last_seen_install_time"
private const val TELEMETRY_NOTIFICATION_CHANNEL_ID = "easyride_driver_location"
private const val DRIVER_ALERT_CHANNEL = "easyride/driver_alerts"
private const val PLAY_INCOMING_RIDE_ALERT = "playIncomingRideAlert"
private const val REQUEST_NOTIFICATION_PERMISSION = "requestNotificationPermission"
private const val SET_SCREEN_PROTECTED = "setScreenProtected"
private const val NOTIFICATION_PERMISSION_REQUEST_CODE = 4107
private const val INCOMING_RIDE_TONE_MS = 800
private const val LOG_TAG = "EasyRideDriver"

class MainActivity : FlutterActivity() {
    private var incomingRideTone: ToneGenerator? = null
    private val mainHandler = Handler(Looper.getMainLooper())
    private val faceCapture = FaceCaptureChannel(this)

    override fun onCreate(savedInstanceState: android.os.Bundle?) {
        resetBackgroundServiceAfterInstall()
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val channels = listOf(
                NotificationChannel(
                    TELEMETRY_NOTIFICATION_CHANNEL_ID,
                    "Driver location",
                    NotificationManager.IMPORTANCE_LOW,
                ).apply {
                    description = "Keeps location sharing active while you are online."
                },
                NotificationChannel(
                    "rides",
                    "Ride requests",
                    NotificationManager.IMPORTANCE_HIGH,
                ).apply {
                    description = "New ride requests and trip updates."
                },
                NotificationChannel(
                    "messages",
                    "Messages",
                    NotificationManager.IMPORTANCE_HIGH,
                ).apply {
                    description = "Chat messages from passengers."
                },
                NotificationChannel(
                    "general",
                    "Updates",
                    NotificationManager.IMPORTANCE_DEFAULT,
                ).apply {
                    description = "Account and credit updates."
                },
            )
            getSystemService(NotificationManager::class.java)
                ?.createNotificationChannels(channels)
        }
        super.onCreate(savedInstanceState)
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        faceCapture.register(flutterEngine.dartExecutor.binaryMessenger)
        PlateTextChannel(applicationContext).register(flutterEngine.dartExecutor.binaryMessenger)
        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            DRIVER_ALERT_CHANNEL,
        ).setMethodCallHandler { call, result ->
            when (call.method) {
                PLAY_INCOMING_RIDE_ALERT -> {
                    playIncomingRideAlert()
                    result.success(null)
                }
                REQUEST_NOTIFICATION_PERMISSION ->
                    result.success(requestNotificationPermission())
                SET_SCREEN_PROTECTED -> {
                    setScreenProtected(call.arguments == true)
                    result.success(null)
                }
                else -> result.notImplemented()
            }
        }
    }

    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        super.onActivityResult(requestCode, resultCode, data)
        faceCapture.onActivityResult(requestCode, resultCode, data)
    }

    private fun setScreenProtected(isProtected: Boolean) {
        if (isProtected) {
            window.addFlags(WindowManager.LayoutParams.FLAG_SECURE)
        } else {
            window.clearFlags(WindowManager.LayoutParams.FLAG_SECURE)
        }
    }

    private fun playIncomingRideAlert() {
        releaseIncomingRideTone()
        val tone = try {
            ToneGenerator(AudioManager.STREAM_NOTIFICATION, ToneGenerator.MAX_VOLUME)
        } catch (error: RuntimeException) {
            Log.w(LOG_TAG, "Unable to create the incoming ride tone", error)
            return
        }
        incomingRideTone = tone
        try {
            tone.startTone(ToneGenerator.TONE_PROP_BEEP2, INCOMING_RIDE_TONE_MS)
        } catch (error: RuntimeException) {
            Log.w(LOG_TAG, "Unable to play the incoming ride tone", error)
            releaseIncomingRideTone()
            return
        }
        mainHandler.postDelayed(
            {
                if (incomingRideTone === tone) releaseIncomingRideTone()
            },
            INCOMING_RIDE_TONE_MS + 200L,
        )
    }

    private fun releaseIncomingRideTone() {
        incomingRideTone?.release()
        incomingRideTone = null
    }

    // Android 13 and later hide every notification of an app that has not
    // been granted this permission, including the online service notice.
    // Returns whether it is granted now; when it is not, the system prompt
    // is shown and the answer applies from then on.
    private fun requestNotificationPermission(): Boolean {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.TIRAMISU) return true
        if (checkSelfPermission(Manifest.permission.POST_NOTIFICATIONS) ==
            PackageManager.PERMISSION_GRANTED
        ) {
            return true
        }
        requestPermissions(
            arrayOf(Manifest.permission.POST_NOTIFICATIONS),
            NOTIFICATION_PERMISSION_REQUEST_CODE,
        )
        return false
    }

    override fun onDestroy() {
        mainHandler.removeCallbacksAndMessages(null)
        releaseIncomingRideTone()
        super.onDestroy()
    }

    private fun resetBackgroundServiceAfterInstall() {
        val installTime = try {
            packageManager.getPackageInfo(packageName, 0).lastUpdateTime
        } catch (error: Exception) {
            Log.w(LOG_TAG, "Unable to read the app install time", error)
            return
        }
        val installPreferences =
            getSharedPreferences(DRIVER_INSTALL_PREFERENCES, MODE_PRIVATE)
        if (installPreferences.getLong(LAST_SEEN_INSTALL_TIME, -1L) == installTime) {
            return
        }
        resetPersistedBackgroundService()
        installPreferences.edit().putLong(LAST_SEEN_INSTALL_TIME, installTime).apply()
    }

    private fun resetPersistedBackgroundService() {
        // The service can outlive a hot reinstall with a callback from an old
        // package. Mark it stopped before destroying it so its watchdog cannot
        // restart the stale isolate while the new Flutter engine boots.
        getSharedPreferences(BACKGROUND_SERVICE_PREFERENCES, MODE_PRIVATE)
            .edit()
            .putBoolean(BACKGROUND_SERVICE_MANUALLY_STOPPED, true)
            .commit()
        stopService(Intent().setClassName(this, BACKGROUND_SERVICE_CLASS))
    }
}
