package app.svoido.android

import android.app.*
import android.content.*
import android.net.Uri
import android.os.Build
import org.json.JSONObject
import java.text.SimpleDateFormat
import java.util.Locale
import java.util.UUID

class ReminderReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        val alarms = Reminders(context)
        when (intent.action) {
            Intent.ACTION_BOOT_COMPLETED, Intent.ACTION_TIME_CHANGED,
            Intent.ACTION_TIMEZONE_CHANGED, Intent.ACTION_MY_PACKAGE_REPLACED -> {
                if (intent.action == Intent.ACTION_MY_PACKAGE_REPLACED) {
                    // Only the retired launcher panels used these values.
                    context.deleteSharedPreferences("planner_widgets")
                    context.getSharedPreferences("focus", Context.MODE_PRIVATE)
                        .edit().remove("title").apply()
                }
                alarms.restore()
                if (intent.action == Intent.ACTION_BOOT_COMPLETED || intent.action == Intent.ACTION_MY_PACKAGE_REPLACED) {
                    DayWidget.schedule(context)
                }
            }
            "fire", "snooze" -> alarms.receive(intent)
        }
    }
}

// SQLite is authoritative. Persist a private projection for cold starts and reboot.
class Reminders @JvmOverloads constructor(
    private val context: Context,
    private val now: () -> Long = System::currentTimeMillis
) {
    private val cache = context.getSharedPreferences("scheduled", Context.MODE_PRIVATE)
    private val manager = context.getSystemService(AlarmManager::class.java)!!
    private val notices = context.getSystemService(NotificationManager::class.java)!!
    private val channel = "task_reminders"
    private val flags = PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT

    fun enabled(): Boolean = notices.areNotificationsEnabled() &&
        (Build.VERSION.SDK_INT < 26 || notices.getNotificationChannel(channel)?.importance != NotificationManager.IMPORTANCE_NONE)

    private fun read(id: String) = cache.getString(id, null)?.let { JSONObject(it) }

    private fun pending(id: String, entry: JSONObject, action: String): PendingIntent {
        val data = Uri.Builder().scheme("svoido").authority("alarm")
            .appendPath(id).appendPath(entry.getString("token")).build()
        if (action == "fire" || action == "snooze") {
            val intent = Intent(context, ReminderReceiver::class.java).setAction(action).setData(data)
            return PendingIntent.getBroadcast(context, 0, intent, flags)
        }
        val intent = Intent(context, MainActivity::class.java).setAction(action)
            .putExtra("alarmId", id).putExtra("token", entry.getString("token"))
            .addFlags(Intent.FLAG_ACTIVITY_SINGLE_TOP or Intent.FLAG_ACTIVITY_CLEAR_TOP)
        // The random token also distinguishes PendingIntents without a Flutter deep link.
        intent.addCategory(entry.getString("token"))
        return PendingIntent.getActivity(context, 0, intent, flags)
    }

    private fun trigger(entry: JSONObject): Long =
        entry.optLong("later").takeIf { it > 0 } ?:
            SimpleDateFormat("yyyy-MM-dd'T'HH:mm", Locale.US).parse(entry.getString("time"))!!.time

    private fun schedule(id: String, entry: JSONObject) {
        if (!entry.optBoolean("sent")) {
            manager.setAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, trigger(entry), pending(id, entry, "fire"))
        }
    }

    private fun cancel(id: String, entry: JSONObject) {
        manager.cancel(pending(id, entry, "fire"))
        notices.cancel(id, 1)
    }

    fun sync(rows: List<Map<String, String>>) {
        val removed = cache.all.keys.toMutableSet()
        val edit = cache.edit()
        for (row in rows) {
            val id = row.getValue("id")
            removed.remove(id)
            val old = read(id)
            val entry = if (old == null || old.getString("time") != row["time"]) {
                if (old != null) cancel(id, old)
                JSONObject().put("token", UUID.randomUUID().toString())
            } else old
            for ((key, value) in row) entry.put(key, value)
            val encoded = entry.toString()
            if (encoded != cache.getString(id, null)) {
                schedule(id, entry)
                edit.putString(id, encoded)
            }
        }
        for (id in removed) {
            read(id)?.let { cancel(id, it) }
            edit.remove(id)
        }
        edit.apply()
    }

    fun restore() {
        for (id in cache.all.keys) read(id)?.let { schedule(id, it) }
    }

    @Suppress("DEPRECATION")
    fun receive(intent: Intent) {
        val path = intent.data?.pathSegments ?: return
        if (path.size != 2) return
        val id = path[0]
        val entry = read(id) ?: return
        if (entry.getString("token") != path[1]) return
        if (intent.action == "snooze") {
            notices.cancel(id, 1)
            entry.put("later", now() + 600000L).put("sent", false)
            schedule(id, entry)
        } else {
            if (entry.optBoolean("sent") || !enabled()) return
            if (trigger(entry) > now()) return schedule(id, entry)
            // Saving a future alarm must not touch the notification channel.
            // Keep the same ID so user sound and importance choices survive.
            if (Build.VERSION.SDK_INT >= 26) {
                val label = entry.getString("label")
                if (notices.getNotificationChannel(channel)?.name?.toString() != label) {
                    notices.createNotificationChannel(NotificationChannel(
                        channel, label, NotificationManager.IMPORTANCE_HIGH
                    ))
                }
            }
            val open = pending(id, entry, "open")
            val builder = if (Build.VERSION.SDK_INT >= 26) Notification.Builder(context, channel)
                else Notification.Builder(context)
            val notice = builder.setSmallIcon(R.drawable.ic_reminder)
                .setContentTitle(entry.getString("title")).setContentText(entry.getString("label"))
                .setVisibility(Notification.VISIBILITY_PRIVATE).setCategory(Notification.CATEGORY_REMINDER)
                .setContentIntent(open).setAutoCancel(true).setOnlyAlertOnce(true)
                .addAction(0, entry.getString("finish"), pending(id, entry, "finish"))
                .addAction(0, entry.getString("snooze"), pending(id, entry, "snooze"))
                .apply {
                    val start = entry.optString("start")
                    if (start.isEmpty()) addAction(0, entry.getString("open"), open)
                    else addAction(0, start, pending(id, entry, "start"))
                }.build()
            try { notices.notify(id, 1, notice) } catch (_: SecurityException) { return }
            entry.put("sent", true)
        }
        cache.edit().putString(id, entry.toString()).apply()
    }

    fun consume(intent: Intent): Map<String, String>? {
        val id = intent.getStringExtra("alarmId") ?: return null
        val entry = read(id) ?: return null
        if (!entry.optBoolean("sent") || intent.getStringExtra("token") != entry.getString("token")) return null
        intent.removeExtra("alarmId")
        notices.cancel(id, 1)
        return mapOf("id" to id, "action" to (intent.action ?: "open"), "time" to entry.getString("time"))
    }
}
