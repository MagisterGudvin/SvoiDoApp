package app.svoido.android

import android.app.*
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.os.Build
import android.os.SystemClock
import android.provider.Settings
import io.flutter.plugin.common.MethodChannel
import java.util.UUID

class FocusReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        val timer = FocusTimer(context)
        if (!timer.matches(intent.getStringExtra("token"))) return
        timer.run(intent.action ?: return)
        FocusTimer.listener?.invokeMethod("changed", null)
    }
}

/** One device-local session. Only transitions write preferences. */
class FocusTimer(private val context: Context) {
    companion object {
        private const val CHANNEL = "svoido_focus"
        private const val NOTICE = 925
        private const val FLAGS = PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT
        var listener: MethodChannel? = null
    }

    private val store = context.getSharedPreferences("focus", Context.MODE_PRIVATE)
    private val alarms = context.getSystemService(AlarmManager::class.java)!!
    private val notices = context.getSystemService(NotificationManager::class.java)!!
    private val boot = Settings.Global.getInt(context.contentResolver, Settings.Global.BOOT_COUNT, -1)

    fun matches(token: String?) = token != null && token == store.getString("token", null)

    fun title() = store.getString("title", "").orEmpty()

    fun action(name: String): PendingIntent {
        val intent = Intent(context, FocusReceiver::class.java).setAction(name)
            .putExtra("token", store.getString("token", ""))
        // Old launcher and notification buttons must never control a later session.
        store.getString("token", null)?.let { intent.addCategory(it) }
        return PendingIntent.getBroadcast(context, NOTICE, intent, FLAGS)
    }

    fun run(command: String, task: String = "", minutes: Int = 0, title: String = ""): Map<String, Any> {
        val now = SystemClock.elapsedRealtime()
        var id = store.getString("id", "").orEmpty()
        if (id.isEmpty() && command != "start") return emptyMap()
        if (command != "start" && task.isNotEmpty() && task != id) return mapOf("id" to id)
        var length = store.getLong("length", 0)
        var since = store.getLong("since", -1)
        var elapsed = store.getLong("elapsed", 0)
        if (store.getInt("boot", -1) != boot || now < since) since = -1
        if (since >= 0) elapsed += now - since
        if (command == "start") {
            require(task.isNotEmpty() && minutes in 0..1440)
            // A second reminder must not replace a running or paused session.
            if (id.isNotEmpty() && (length == 0L || elapsed < length)) return run("state", task)
            id = task
            length = minutes * 60000L
            elapsed = 0
            since = now
        }
        if (command == "stop") {
            alarms.cancel(action("end"))
            notices.cancel(NOTICE)
            store.edit().clear().apply()
            return emptyMap()
        }
        val finished = length > 0 && elapsed >= length
        if (finished) elapsed = length
        val running = !finished && command != "pause" && (since >= 0 || command == "resume")
        if (command != "state" || (finished && since >= 0)) {
            alarms.cancel(action("end"))
            store.edit().apply {
                if (command == "start") putString("title", title.take(160))
            }.putString("id", id).putLong("length", length).putInt("boot", boot)
                .putLong("since", if (running) now else -1L).putLong("elapsed", elapsed)
                .putString("token", UUID.randomUUID().toString()).apply()
            if (running && length > 0) {
                alarms.setAndAllowWhileIdle(AlarmManager.ELAPSED_REALTIME_WAKEUP,
                    now + length - elapsed, action("end"))
            }
            show(id, running, finished, length, elapsed)
        }
        return mapOf("id" to id, "length" to length, "elapsed" to elapsed, "running" to running)
    }

    @Suppress("DEPRECATION")
    private fun show(id: String, running: Boolean, finished: Boolean, length: Long, elapsed: Long) {
        val title = context.getString(R.string.focus_name)
        if (Build.VERSION.SDK_INT >= 26) {
            notices.createNotificationChannel(NotificationChannel(CHANNEL, title, NotificationManager.IMPORTANCE_DEFAULT))
        }
        if (!notices.areNotificationsEnabled()) return
        val open = Intent(context, MainActivity::class.java).putExtra(DayWidget.NAV, "focus/$id")
            .setAction("app.svoido.android.FOCUS")
            .addFlags(Intent.FLAG_ACTIVITY_CLEAR_TOP or Intent.FLAG_ACTIVITY_SINGLE_TOP)
        val builder = if (Build.VERSION.SDK_INT >= 26) Notification.Builder(context, CHANNEL)
            else Notification.Builder(context)
        builder.setSmallIcon(R.drawable.ic_reminder).setContentTitle(title)
            .setContentIntent(PendingIntent.getActivity(context, NOTICE, open, FLAGS))
            .setOngoing(running).setOnlyAlertOnce(!finished).setShowWhen(running)
        if (running) {
            builder.setUsesChronometer(true).setChronometerCountDown(length > 0)
                .setWhen(System.currentTimeMillis() + length - elapsed)
        } else builder.setContentText(context.getString(if (finished) R.string.focus_done else R.string.focus_paused))
        if (!finished) {
            builder.addAction(0, context.getString(if (running) R.string.focus_pause else R.string.focus_resume),
                action(if (running) "pause" else "resume"))
        }
        builder.addAction(0, context.getString(R.string.focus_stop), action("stop"))
        try { notices.notify(NOTICE, builder.build()) } catch (_: SecurityException) { }
    }
}
