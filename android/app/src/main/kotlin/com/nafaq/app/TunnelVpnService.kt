package com.nafaq.app

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import android.net.VpnService
import android.os.Build

/**
 * خدمة الـVPN. النسخة دي بتجهّز كل حاجة حوالين الخدمة (إذن + خدمة أمامية + إشعار + إيقاف)
 * لكن لسه مش بتبني الـ tun interface ولا بتوجّه الترافيك.
 *
 * الخطوة الجاية (البروتوكول): هنا بالظبط هيتبني الـ Builder و establish()،
 * وبعدها القراءة والكتابة على الـ tun حسب البروتوكول (HTTP Custom / OpenVPN / V2Ray).
 * مش بنعمل establish() دلوقتي بقصد: لو عملناه من غير بروتوكول حقيقي، نت المستخدم هيقف.
 */
class TunnelVpnService : VpnService() {

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        if (intent?.action == ACTION_STOP) {
            shutdown()
            return START_NOT_STICKY
        }
        createChannel()
        startForeground(NOTIF_ID, buildNotification())
        isRunning = true
        return START_STICKY
    }

    override fun onDestroy() {
        isRunning = false
        super.onDestroy()
    }

    override fun onRevoke() {
        isRunning = false
        stopSelf()
    }

    private fun shutdown() {
        isRunning = false
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.N) {
            stopForeground(STOP_FOREGROUND_REMOVE)
        } else {
            @Suppress("DEPRECATION")
            stopForeground(true)
        }
        stopSelf()
    }

    private fun createChannel() {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) return
        val manager = getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
        if (manager.getNotificationChannel(CHANNEL_ID) == null) {
            val channel = NotificationChannel(
                CHANNEL_ID,
                "حالة النفق",
                NotificationManager.IMPORTANCE_LOW
            )
            channel.description = "بيبان وقت ما إذن الـVPN مفعّل"
            manager.createNotificationChannel(channel)
        }
    }

    private fun buildNotification(): Notification {
        val openApp = PendingIntent.getActivity(
            this,
            0,
            Intent(this, MainActivity::class.java),
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )
        val builder = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            Notification.Builder(this, CHANNEL_ID)
        } else {
            @Suppress("DEPRECATION")
            Notification.Builder(this)
        }
        return builder
            .setContentTitle("نفق — الإذن مفعّل")
            .setContentText("البروتوكول لسه مش متفعّل في النسخة دي")
            .setSmallIcon(android.R.drawable.ic_lock_lock)
            .setOngoing(true)
            .setContentIntent(openApp)
            .build()
    }

    companion object {
        const val ACTION_START = "com.nafaq.app.action.START"
        const val ACTION_STOP = "com.nafaq.app.action.STOP"
        private const val CHANNEL_ID = "nafaq_tunnel"
        private const val NOTIF_ID = 4101

        @Volatile
        var isRunning: Boolean = false
            private set

        fun start(context: Context) {
            val intent = Intent(context, TunnelVpnService::class.java).setAction(ACTION_START)
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                context.startForegroundService(intent)
            } else {
                context.startService(intent)
            }
        }

        fun stop(context: Context) {
            isRunning = false
            context.stopService(Intent(context, TunnelVpnService::class.java))
        }
    }
}
