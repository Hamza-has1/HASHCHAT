package com.hashchat.supabase.hashchat_supabase

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.app.Service
import android.content.Context
import android.content.Intent
import android.content.pm.ServiceInfo
import android.media.AudioAttributes
import android.media.RingtoneManager
import android.net.ConnectivityManager
import android.net.Network
import android.net.NetworkCapabilities
import android.net.NetworkRequest
import android.os.Build
import android.os.IBinder
import androidx.core.app.NotificationCompat

class HashChatKeepAliveService : Service() {

    companion object {
        const val CHANNEL_KEEP_ALIVE = "hashchat_keep_alive_v1"
        const val CHANNEL_MESSAGES = "hashchat_messages_v3"
        const val CHANNEL_CALLS = "hashchat_calls_v3"
        const val KEEP_ALIVE_NOTIF_ID = 90421
        const val ACTION_START = "com.hashchat.supabase.START_KEEP_ALIVE"
        const val ACTION_STOP = "com.hashchat.supabase.STOP_KEEP_ALIVE"
        const val ACTION_FOREGROUND_STATE = "com.hashchat.supabase.FOREGROUND_STATE"
        const val EXTRA_IS_FOREGROUND = "is_foreground"
        const val PREF_IS_FOREGROUND = "hc_native_is_foreground"

        @Volatile
        var isAppInForeground: Boolean = false

        @Volatile
        var onNetworkAvailableListener: (() -> Unit)? = null

        fun persistForegroundState(context: Context, isFg: Boolean) {
            isAppInForeground = isFg
            try {
                context.getSharedPreferences("FlutterSharedPreferences", Context.MODE_PRIVATE)
                    .edit()
                    .putBoolean(PREF_IS_FOREGROUND, isFg)
                    .apply()
            } catch (_: Exception) {}
        }

        fun loadForegroundState(context: Context): Boolean {
            return try {
                context.getSharedPreferences("FlutterSharedPreferences", Context.MODE_PRIVATE)
                    .getBoolean(PREF_IS_FOREGROUND, false)
            } catch (_: Exception) {
                isAppInForeground
            }
        }
    }

    private var connectivityCallback: ConnectivityManager.NetworkCallback? = null

    override fun onBind(intent: Intent?): IBinder? = null

    override fun onCreate() {
        super.onCreate()
        isAppInForeground = loadForegroundState(this)
        createChannels()
        registerNetworkCallback()
    }

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        return try {
            when (intent?.action) {
                ACTION_STOP -> {
                    unregisterNetworkCallback()
                    try {
                        stopForeground(STOP_FOREGROUND_REMOVE)
                    } catch (_: Throwable) {}
                    stopSelf()
                    START_NOT_STICKY
                }
                ACTION_FOREGROUND_STATE -> {
                    val fg = intent.getBooleanExtra(EXTRA_IS_FOREGROUND, false)
                    persistForegroundState(this, fg)
                    ensureForeground()
                    START_STICKY
                }
                else -> {
                    isAppInForeground = loadForegroundState(this)
                    ensureForeground()
                    START_STICKY
                }
            }
        } catch (_: Throwable) {
            START_STICKY
        }
    }

    override fun onTaskRemoved(rootIntent: Intent?) {
        persistForegroundState(this, false)
        super.onTaskRemoved(rootIntent)
    }

    override fun onDestroy() {
        unregisterNetworkCallback()
        super.onDestroy()
    }

    private fun registerNetworkCallback() {
        if (connectivityCallback != null) return
        try {
            val cm = getSystemService(Context.CONNECTIVITY_SERVICE) as ConnectivityManager
            val request = NetworkRequest.Builder()
                .addCapability(NetworkCapabilities.NET_CAPABILITY_INTERNET)
                .build()
            val cb = object : ConnectivityManager.NetworkCallback() {
                override fun onAvailable(network: Network) {
                    onNetworkAvailableListener?.invoke()
                }
            }
            cm.registerNetworkCallback(request, cb)
            connectivityCallback = cb
        } catch (_: Exception) {}
    }

    private fun unregisterNetworkCallback() {
        try {
            val cb = connectivityCallback ?: return
            val cm = getSystemService(Context.CONNECTIVITY_SERVICE) as ConnectivityManager
            cm.unregisterNetworkCallback(cb)
        } catch (_: Exception) {}
        connectivityCallback = null
    }

    private fun createChannels() {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) return
        val nm = getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager

        val keepAlive = NotificationChannel(
            CHANNEL_KEEP_ALIVE,
            "HashChat Background Service",
            NotificationManager.IMPORTANCE_MIN
        ).apply {
            description = "Foreground notification channel for HashChat"
            setShowBadge(false)
            setSound(null, null)
            enableVibration(false)
        }
        nm.createNotificationChannel(keepAlive)

        val msgChannel = NotificationChannel(
            CHANNEL_MESSAGES,
            "HashChat Messages",
            NotificationManager.IMPORTANCE_HIGH
        ).apply {
            description = "Message notifications with built-in alert sound"
            enableVibration(true)
            val soundUri = RingtoneManager.getDefaultUri(RingtoneManager.TYPE_NOTIFICATION)
            setSound(
                soundUri,
                AudioAttributes.Builder()
                    .setUsage(AudioAttributes.USAGE_NOTIFICATION)
                    .setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION)
                    .build()
            )
        }
        nm.createNotificationChannel(msgChannel)

        val callChannel = NotificationChannel(
            CHANNEL_CALLS,
            "HashChat Calls",
            NotificationManager.IMPORTANCE_MAX
        ).apply {
            description = "Incoming audio & video call ringtone notifications"
            enableVibration(true)
            val ringUri = RingtoneManager.getDefaultUri(RingtoneManager.TYPE_RINGTONE)
            setSound(
                ringUri,
                AudioAttributes.Builder()
                    .setUsage(AudioAttributes.USAGE_NOTIFICATION_RINGTONE)
                    .setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION)
                    .build()
            )
        }
        nm.createNotificationChannel(callChannel)
    }

    private fun buildKeepAliveNotification(): Notification {
        val openIntent = packageManager.getLaunchIntentForPackage(packageName)
        val pi = PendingIntent.getActivity(
            this,
            0,
            openIntent ?: Intent(),
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )
        return NotificationCompat.Builder(this, CHANNEL_KEEP_ALIVE)
            .setSmallIcon(R.mipmap.ic_launcher)
            .setContentTitle("HashChat")
            .setContentText("Frontend active")
            .setOngoing(true)
            .setSilent(true)
            .setPriority(NotificationCompat.PRIORITY_MIN)
            .setCategory(NotificationCompat.CATEGORY_SERVICE)
            .setContentIntent(pi)
            .build()
    }

    private fun ensureForeground() {
        try {
            val notif = buildKeepAliveNotification()
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
                startForeground(
                    KEEP_ALIVE_NOTIF_ID,
                    notif,
                    ServiceInfo.FOREGROUND_SERVICE_TYPE_DATA_SYNC
                )
            } else {
                startForeground(KEEP_ALIVE_NOTIF_ID, notif)
            }
        } catch (_: Throwable) {}
    }
}
