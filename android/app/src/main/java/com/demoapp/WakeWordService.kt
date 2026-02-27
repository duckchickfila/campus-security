package com.demoapp

import android.app.*
import android.content.Context
import android.content.Intent
import android.os.Build
import android.os.IBinder
import android.util.Log
import androidx.core.app.NotificationCompat
import ai.picovoice.porcupine.PorcupineManager

class WakeWordService : Service() {

    private var porcupineManager: PorcupineManager? = null
    private val FOREGROUND_CHANNEL_ID = "wakeword_channel"
    private val SOS_CHANNEL_ID = "sos_trigger_channel"

    override fun onCreate() {
        super.onCreate()
        startForegroundService()
        startWakeWordDetection()
    }

    private fun startForegroundService() {

        val manager = getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager

        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val channel = NotificationChannel(
                FOREGROUND_CHANNEL_ID,
                "Wake Word Detection",
                NotificationManager.IMPORTANCE_LOW
            )
            manager.createNotificationChannel(channel)
        }

        val notification = NotificationCompat.Builder(this, FOREGROUND_CHANNEL_ID)
            .setContentTitle("SOS Listening")
            .setContentText("Listening for wake word...")
            .setSmallIcon(android.R.drawable.ic_btn_speak_now)
            .setOngoing(true)
            .build()

        startForeground(1, notification)
    }

    private fun startWakeWordDetection() {
        try {

            porcupineManager = PorcupineManager.Builder()
                .setAccessKey("I058R/oB6ixEU8t58gOyCnORRCKwd8+1Y+nmNvW/B8En0491ILkz9w==")
                .setKeywordPath("sos.ppn")
                .setSensitivity(0.9f)
                .build(this) {
                    Log.d("WAKEWORD", "Wake word detected!")
                    triggerSOS()
                }

            porcupineManager?.start()

            Log.d("WAKEWORD", "Wake word detection started")

        } catch (e: Exception) {
            Log.e("WAKEWORD", "Error initializing Porcupine", e)
        }
    }

    private fun triggerSOS() {

        Log.d("WAKEWORD", "TriggerSOS function entered")

        val intent = Intent(this, MainActivity::class.java).apply {
            flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP
            putExtra("openRecordingScreen", true)
        }

        val pendingIntent = PendingIntent.getActivity(
            this,
            0,
            intent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )

        val manager = getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager

        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val channel = NotificationChannel(
                SOS_CHANNEL_ID,
                "SOS Alerts",
                NotificationManager.IMPORTANCE_HIGH
            )
            channel.enableVibration(true)
            channel.lockscreenVisibility = Notification.VISIBILITY_PUBLIC
            manager.createNotificationChannel(channel)
        }

        val notification = NotificationCompat.Builder(this, SOS_CHANNEL_ID)
            .setSmallIcon(android.R.drawable.ic_dialog_alert)
            .setContentTitle("🚨 SOS Activated")
            .setContentText("Tap to open emergency recording")
            .setPriority(NotificationCompat.PRIORITY_MAX)
            .setCategory(NotificationCompat.CATEGORY_ALARM)
            .setContentIntent(pendingIntent)
            .setAutoCancel(true)
            .build()

        manager.notify(9999, notification)
    }

    override fun onDestroy() {
        super.onDestroy()
        porcupineManager?.stop()
        porcupineManager?.delete()
    }

    override fun onBind(intent: Intent?): IBinder? = null
}