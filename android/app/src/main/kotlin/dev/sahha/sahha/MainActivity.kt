package dev.sahha.sahha

import android.content.Intent
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private var linkChannel: MethodChannel? = null
    private var pendingAction: String? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        val messenger = flutterEngine.dartExecutor.binaryMessenger
        linkChannel = MethodChannel(messenger, "dev.sahha.sahha/links")
        MethodChannel(messenger, "dev.sahha.sahha/widget").setMethodCallHandler { call, result ->
            when (call.method) {
                "update" -> {
                    @Suppress("UNCHECKED_CAST")
                    val values = call.arguments as? Map<String, Any?> ?: emptyMap()
                    MufasaWidgetProvider.saveValues(this, values)
                    MufasaWidgetProvider.refreshAll(this)
                    result.success(true)
                }
                "ready" -> {
                    flushPending()
                    result.success(true)
                }
                else -> result.notImplemented()
            }
        }
        MethodChannel(messenger, "dev.sahha.sahha/rest").setMethodCallHandler { call, result ->
            when (call.method) {
                "schedule" -> {
                    val seconds = call.argument<Int>("seconds") ?: 0
                    val title = call.argument<String>("title") ?: ""
                    val body = call.argument<String>("body") ?: ""
                    val channel = call.argument<String>("channel") ?: "Rest timer"
                    ensureNotificationPermission()
                    RestNotifier.schedule(this, seconds, title, body, channel)
                    result.success(true)
                }
                "cancel" -> {
                    RestNotifier.cancel(this)
                    result.success(true)
                }
                "notifyNow" -> {
                    val title = call.argument<String>("title") ?: ""
                    val body = call.argument<String>("body") ?: ""
                    val channel = call.argument<String>("channel") ?: "Rest timer"
                    RestNotifier.cancel(this)
                    RestNotifier.notify(this, title, body, channel)
                    result.success(true)
                }
                else -> result.notImplemented()
            }
        }
        pendingAction = actionFromIntent(intent)
    }

    /// Android 13 and later need the user to allow notifications before any can
    /// be posted, including the rest timer alert.
    private fun ensureNotificationPermission() {
        if (android.os.Build.VERSION.SDK_INT < 33) return
        if (checkSelfPermission(android.Manifest.permission.POST_NOTIFICATIONS) ==
            android.content.pm.PackageManager.PERMISSION_GRANTED
        ) return
        requestPermissions(arrayOf(android.Manifest.permission.POST_NOTIFICATIONS), 9001)
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        setIntent(intent)
        actionFromIntent(intent)?.let { send(it) }
    }

    private fun actionFromIntent(intent: Intent?): String? = when (intent?.action) {
        ACTION_ADD_MEAL -> "add_meal"
        ACTION_START_WORKOUT -> "start_workout"
        else -> null
    }

    private fun send(action: String) {
        val channel = linkChannel
        if (channel == null) {
            pendingAction = action
        } else {
            channel.invokeMethod("open", action)
        }
    }

    private fun flushPending() {
        val action = pendingAction ?: return
        pendingAction = null
        linkChannel?.invokeMethod("open", action)
    }

    companion object {
        const val ACTION_ADD_MEAL = "dev.sahha.sahha.ADD_MEAL"
        const val ACTION_START_WORKOUT = "dev.sahha.sahha.START_WORKOUT"
    }
}
