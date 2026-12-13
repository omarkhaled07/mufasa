package dev.sahha.sahha

import android.app.AlarmManager
import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import android.media.AudioAttributes
import android.media.RingtoneManager
import android.os.Build

/// Rest timer alerts: a notification channel with sound and vibration, an alarm
/// that fires it while the app sleeps, and one notification id so repeated
/// posts replace each other instead of stacking.
object RestNotifier {
    private const val CHANNEL_ID = "rest_timer"
    private const val NOTIFICATION_ID = 4242
    private const val ALARM_REQUEST = 4242

    fun ensureChannel(context: Context, channelName: String) {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) return
        val manager =
            context.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
        if (manager.getNotificationChannel(CHANNEL_ID) != null) return
        val channel = NotificationChannel(
            CHANNEL_ID,
            channelName,
            NotificationManager.IMPORTANCE_HIGH
        )
        channel.enableVibration(true)
        channel.vibrationPattern = longArrayOf(0, 400, 180, 400)
        channel.enableLights(true)
        val attrs = AudioAttributes.Builder()
            .setUsage(AudioAttributes.USAGE_NOTIFICATION_EVENT)
            .setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION)
            .build()
        channel.setSound(
            RingtoneManager.getDefaultUri(RingtoneManager.TYPE_NOTIFICATION),
            attrs
        )
        manager.createNotificationChannel(channel)
    }

    @Suppress("DEPRECATION")
    fun notify(context: Context, title: String, body: String, channelName: String) {
        ensureChannel(context, channelName)
        val manager =
            context.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
        val open = context.packageManager.getLaunchIntentForPackage(context.packageName)
        val contentIntent = if (open == null) null else PendingIntent.getActivity(
            context, 0, open,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )
        val builder = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            Notification.Builder(context, CHANNEL_ID)
        } else {
            Notification.Builder(context)
                .setPriority(Notification.PRIORITY_HIGH)
                .setDefaults(Notification.DEFAULT_SOUND or Notification.DEFAULT_VIBRATE)
        }
        builder.setSmallIcon(R.drawable.ic_stat_rest)
            .setContentTitle(title)
            .setContentText(body)
            .setAutoCancel(true)
        if (contentIntent != null) builder.setContentIntent(contentIntent)
        try {
            manager.notify(NOTIFICATION_ID, builder.build())
        } catch (_: SecurityException) {
            // Notifications blocked by the user: the in-app alert still runs.
        }
    }

    fun schedule(
        context: Context,
        seconds: Int,
        title: String,
        body: String,
        channelName: String
    ) {
        ensureChannel(context, channelName)
        val alarm = context.getSystemService(Context.ALARM_SERVICE) as AlarmManager
        val at = System.currentTimeMillis() + seconds * 1000L
        try {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S &&
                !alarm.canScheduleExactAlarms()
            ) {
                alarm.setAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, at, pending(context, title, body, channelName))
            } else {
                alarm.setExactAndAllowWhileIdle(
                    AlarmManager.RTC_WAKEUP, at, pending(context, title, body, channelName)
                )
            }
        } catch (_: SecurityException) {
            alarm.setAndAllowWhileIdle(
                AlarmManager.RTC_WAKEUP, at, pending(context, title, body, channelName)
            )
        }
    }

    fun cancel(context: Context) {
        val alarm = context.getSystemService(Context.ALARM_SERVICE) as AlarmManager
        alarm.cancel(pending(context, "", "", ""))
        val manager =
            context.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
        manager.cancel(NOTIFICATION_ID)
    }

    private fun pending(
        context: Context,
        title: String,
        body: String,
        channelName: String
    ): PendingIntent {
        val intent = Intent(context, RestAlarmReceiver::class.java).apply {
            putExtra("title", title)
            putExtra("body", body)
            putExtra("channel", channelName)
        }
        return PendingIntent.getBroadcast(
            context, ALARM_REQUEST, intent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )
    }
}

/// Fires when the rest alarm goes off, even if the app is not running.
class RestAlarmReceiver : android.content.BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        val title = intent.getStringExtra("title") ?: ""
        val body = intent.getStringExtra("body") ?: ""
        val channel = intent.getStringExtra("channel") ?: "Rest timer"
        RestNotifier.notify(context, title, body, channel)
    }
}
