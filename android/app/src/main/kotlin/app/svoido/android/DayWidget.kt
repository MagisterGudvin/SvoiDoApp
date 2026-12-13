package app.svoido.android

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.net.Uri
import android.view.View
import android.widget.RemoteViews
import androidx.work.Data
import androidx.work.ExistingWorkPolicy
import androidx.work.OneTimeWorkRequest
import androidx.work.WorkManager

class DayWidget : AppWidgetProvider() {
    override fun onUpdate(context: Context, manager: AppWidgetManager, ids: IntArray) {
        schedule(context)
    }

    override fun onReceive(context: Context, intent: Intent) {
        when (intent.action) {
            FINISH -> {
                val id = intent.getStringExtra("id") ?: return
                val day = intent.getStringExtra("day") ?: return
                schedule(context, id, day)
            }
            Intent.ACTION_DATE_CHANGED, Intent.ACTION_TIME_CHANGED,
            Intent.ACTION_TIMEZONE_CHANGED, Intent.ACTION_LOCALE_CHANGED -> schedule(context)
            else -> super.onReceive(context, intent)
        }
    }

    companion object {
        const val NAV = "dayDestination"
        private const val FINISH = "app.svoido.android.DAY_FINISH"
        private const val FLAGS = PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE

        fun installed(c: Context) = AppWidgetManager.getInstance(c)
            .getAppWidgetIds(ComponentName(c, DayWidget::class.java)).isNotEmpty()

        fun schedule(c: Context, id: String = "", day: String = "") {
            if (!installed(c)) return
            val data = Data.Builder().putBoolean("widget", true).putString("id", id).putString("day", day).build()
            val job = OneTimeWorkRequest.Builder(SyncWorker::class.java).setInputData(data).build()
            WorkManager.getInstance(c).enqueueUniqueWork("svoido.day", ExistingWorkPolicy.APPEND_OR_REPLACE, job)
        }

        private fun open(c: Context, destination: String): PendingIntent {
            val intent = Intent(c, MainActivity::class.java).putExtra(NAV, destination)
                .setAction("app.svoido.android.DAY.$destination")
                .addFlags(Intent.FLAG_ACTIVITY_CLEAR_TOP or Intent.FLAG_ACTIVITY_SINGLE_TOP)
            return PendingIntent.getActivity(c, 0, intent, FLAGS)
        }

        fun publish(c: Context, data: Map<String, Any>) {
            if (!installed(c)) return
            AppWidgetManager.getInstance(c).updateAppWidget(ComponentName(c, DayWidget::class.java), render(c, data))
        }

        @JvmStatic
        @Suppress("UNCHECKED_CAST")
        fun render(c: Context, data: Map<String, Any>): RemoteViews {
            val panel = RemoteViews(c.packageName, R.layout.day_widget)
            val rows = data["rows"] as List<Map<String, String>>
            val day = data["day"] as String
            panel.setTextViewText(R.id.day_header, data["title"] as String)
            panel.setContentDescription(R.id.day_add, data["add"] as String)
            panel.setOnClickPendingIntent(R.id.day_header, open(c, "day"))
            panel.setOnClickPendingIntent(R.id.day_add, open(c, "add"))
            panel.setOnClickPendingIntent(R.id.day_empty, open(c, "day"))
            panel.setTextViewText(R.id.day_empty, data["empty"] as String)
            panel.setViewVisibility(R.id.day_empty, if (rows.isEmpty()) View.VISIBLE else View.GONE)
            panel.removeAllViews(R.id.day_rows)
            for (task in rows.take(3)) {
                val id = task.getValue("id")
                val title = task.getValue("title")
                val row = RemoteViews(c.packageName, R.layout.day_row)
                row.setTextViewText(R.id.day_task, title)
                row.setContentDescription(R.id.day_finish, "${data["finish"]} $title")
                row.setContentDescription(R.id.day_star, data["important"] as String)
                row.setViewVisibility(R.id.day_star, if (task["important"] == "true") View.VISIBLE else View.INVISIBLE)
                row.setOnClickPendingIntent(R.id.day_task, open(c, "task/$id"))
                row.setOnClickPendingIntent(R.id.day_star, open(c, "task/$id"))
                val intent = Intent(c, DayWidget::class.java).setAction(FINISH)
                    .setData(Uri.Builder().scheme("svoido").authority("finish").appendPath(day).appendPath(id).build())
                    .putExtra("id", id).putExtra("day", day)
                row.setOnClickPendingIntent(R.id.day_finish, PendingIntent.getBroadcast(c, 0, intent, FLAGS))
                panel.addView(R.id.day_rows, row)
            }
            return panel
        }
    }
}
