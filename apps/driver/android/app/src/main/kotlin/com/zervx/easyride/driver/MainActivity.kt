package com.zervx.easyride.driver

import android.app.NotificationChannel
import android.app.NotificationManager
import android.content.ActivityNotFoundException
import android.content.Intent
import android.media.AudioManager
import android.media.ToneGenerator
import android.net.Uri
import android.os.Build
import android.os.Handler
import android.os.Looper
import android.os.PowerManager
import android.provider.Settings
import android.util.Log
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
private const val DRIVER_BATTERY_CHANNEL = "easyride/driver_battery"
private const val IS_IGNORING_BATTERY_OPTIMIZATIONS =
    "isIgnoringBatteryOptimizations"
private const val OPEN_BATTERY_OPTIMIZATION_SETTINGS =
    "openBatteryOptimizationSettings"
private const val INCOMING_RIDE_TONE_MS = 800
private const val LOG_TAG = "EasyRideDriver"

class MainActivity : FlutterActivity() {
    private var incomingRideTone: ToneGenerator? = null
    private val mainHandler = Handler(Looper.getMainLooper())

    override fun onCreate(savedInstanceState: android.os.Bundle?) {
        resetBackgroundServiceAfterInstall()
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val channel = NotificationChannel(
                TELEMETRY_NOTIFICATION_CHANNEL_ID,
                "Driver location",
                NotificationManager.IMPORTANCE_LOW,
            ).apply {
                description = "Keeps location sharing active while you are online."
            }
            getSystemService(NotificationManager::class.java)
                ?.createNotificationChannel(channel)
        }
        super.onCreate(savedInstanceState)
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            DRIVER_ALERT_CHANNEL,
        ).setMethodCallHandler { call, result ->
            when (call.method) {
                PLAY_INCOMING_RIDE_ALERT -> {
                    playIncomingRideAlert()
                    result.success(null)
                }
                else -> result.notImplemented()
            }
        }
        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            DRIVER_BATTERY_CHANNEL,
        ).setMethodCallHandler { call, result ->
            when (call.method) {
                IS_IGNORING_BATTERY_OPTIMIZATIONS ->
                    result.success(isIgnoringBatteryOptimizations())
                OPEN_BATTERY_OPTIMIZATION_SETTINGS ->
                    result.success(openBatteryOptimizationSettings())
                else -> result.notImplemented()
            }
        }
    }

    private fun playIncomingRideAlert() {
        releaseIncomingRideTone()
        // The notification stream follows the phone's silent and Do Not
        // Disturb settings, unlike the alarm stream. Some audio drivers refuse
        // to create a tone generator; the alert is then skipped, not fatal.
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
        // Free the native audio handle once the tone has finished.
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

    private fun isIgnoringBatteryOptimizations(): Boolean {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.M) return true
        val powerManager = getSystemService(POWER_SERVICE) as? PowerManager
            ?: return true
        return powerManager.isIgnoringBatteryOptimizations(packageName)
    }

    // Opens the list where the driver can turn battery optimization off for
    // this app, or the app details page on phones without that list. The
    // direct exemption prompt is not used: it needs a permission that app
    // stores allow only for a few kinds of app.
    private fun openBatteryOptimizationSettings(): Boolean {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.M) return false
        val intents = listOf(
            Intent(Settings.ACTION_IGNORE_BATTERY_OPTIMIZATION_SETTINGS),
            Intent(
                Settings.ACTION_APPLICATION_DETAILS_SETTINGS,
                Uri.fromParts("package", packageName, null),
            ),
        )
        for (intent in intents) {
            try {
                startActivity(intent)
                return true
            } catch (error: ActivityNotFoundException) {
                Log.w(LOG_TAG, "Battery settings screen is unavailable", error)
            }
        }
        return false
    }

    override fun onDestroy() {
        mainHandler.removeCallbacksAndMessages(null)
        releaseIncomingRideTone()
        super.onDestroy()
    }

    private fun resetBackgroundServiceAfterInstall() {
        // Android recreates this screen while the tracking service keeps
        // running, for example after freeing memory during a trip. Only a
        // service left from an earlier install or update is stale.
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
