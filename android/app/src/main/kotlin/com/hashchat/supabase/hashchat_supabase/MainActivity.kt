package com.hashchat.supabase.hashchat_supabase

import android.content.Intent
import android.net.Uri
import android.os.Build
import android.os.Handler
import android.os.Looper
import android.view.WindowManager
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private val channelName = "com.hashchat.supabase/keep_alive"
    private val mainHandler = Handler(Looper.getMainLooper())

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        val channel = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, channelName)
        HashChatKeepAliveService.onNetworkAvailableListener = {
            mainHandler.post {
                try {
                    channel.invokeMethod("onNetworkRestored", null)
                } catch (_: Throwable) {}
            }
        }
        channel.setMethodCallHandler { call, result ->
                when (call.method) {
                    "openUrl" -> {
                        val url = call.argument<String>("url") ?: ""
                        if (url.isNotEmpty()) {
                            try {
                                val normalized = if (url.startsWith("http://") || url.startsWith("https://") || url.contains("://")) {
                                    url
                                } else {
                                    "https://$url"
                                }
                                val intent = Intent(Intent.ACTION_VIEW, Uri.parse(normalized)).apply {
                                    addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                                }
                                startActivity(intent)
                                result.success(true)
                            } catch (_: Throwable) {
                                result.success(false)
                            }
                        } else {
                            result.success(false)
                        }
                    }
                    "startService" -> {
                        try {
                            val intent = Intent(this, HashChatKeepAliveService::class.java).apply {
                                action = HashChatKeepAliveService.ACTION_START
                            }
                            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                                startForegroundService(intent)
                            } else {
                                startService(intent)
                            }
                        } catch (_: Throwable) {}
                        result.success(true)
                    }
                    "stopService" -> {
                        try {
                            val intent = Intent(this, HashChatKeepAliveService::class.java).apply {
                                action = HashChatKeepAliveService.ACTION_STOP
                            }
                            startService(intent)
                        } catch (_: Throwable) {}
                        result.success(true)
                    }
                    "setForeground" -> {
                        val isFg = call.argument<Boolean>("isForeground") ?: true
                        HashChatKeepAliveService.persistForegroundState(this, isFg)
                        try {
                            val intent = Intent(this, HashChatKeepAliveService::class.java).apply {
                                action = HashChatKeepAliveService.ACTION_FOREGROUND_STATE
                                putExtra(HashChatKeepAliveService.EXTRA_IS_FOREGROUND, isFg)
                            }
                            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                                startForegroundService(intent)
                            } else {
                                startService(intent)
                            }
                        } catch (_: Throwable) {}
                        result.success(true)
                    }
                    "setSecureScreen" -> {
                        val enabled = call.argument<Boolean>("enabled") ?: false
                        mainHandler.post {
                            try {
                                if (enabled) {
                                    window.addFlags(WindowManager.LayoutParams.FLAG_SECURE)
                                } else {
                                    window.clearFlags(WindowManager.LayoutParams.FLAG_SECURE)
                                }
                            } catch (_: Throwable) {}
                        }
                        result.success(true)
                    }
                    else -> result.notImplemented()
                }
            }
    }

    override fun onDestroy() {
        HashChatKeepAliveService.onNetworkAvailableListener = null
        super.onDestroy()
    }
}
