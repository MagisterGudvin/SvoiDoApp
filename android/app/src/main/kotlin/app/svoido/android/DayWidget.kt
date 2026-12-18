package app.svoido.android

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.net.Uri
import android.os.Build
import android.os.Bundle
import android.text.format.DateFormat
import android.util.SizeF
import java.text.SimpleDateFormat
import java.util.Locale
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

    override fun onAppWidgetOptionsChanged(
        context: Context, manager: AppWidgetManager, id: Int, options: Bundle
    ) {
        // Android 12+ picks the matching RemoteViews locally during a resize.
        if (Build.VERSION.SDK_INT < 31) schedule(context)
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
            if (!installed(c) && !PlannerWidget.installed(c)) return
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

        private const val MAX_ROWS = 6
        private const val CHROME_DP = 64 // 48dp header and two 8dp insets
        private const val ROW_DP = 48

        private fun capacity(height: Int): Int =
            if (height <= 0) 3 else ((height - CHROME_DP) / ROW_DP).coerceIn(1, MAX_ROWS)

        fun publish(c: Context, data: Map<String, Any>) {
            val manager = AppWidgetManager.getInstance(c)
            val ids = manager.getAppWidgetIds(ComponentName(c, DayWidget::class.java))
            if (ids.isEmpty()) return
            val count = (data["rows"] as List<*>).size.coerceIn(1, MAX_ROWS)
            if (Build.VERSION.SDK_INT >= 31) {
                val responsive = (1..count).associate { n ->
                    SizeF(180f, (CHROME_DP + n * ROW_DP).toFloat()) to render(c, data, n)
                }
                manager.updateAppWidget(ids, RemoteViews(responsive))
            } else {
                for (id in ids) {
                    val options = manager.getAppWidgetOptions(id)
                    val tall = minOf(count, capacity(options.getInt(AppWidgetManager.OPTION_APPWIDGET_MAX_HEIGHT)))
                    val short = minOf(count, capacity(options.getInt(AppWidgetManager.OPTION_APPWIDGET_MIN_HEIGHT)))
                    val portrait = render(c, data, tall)
                    val views = if (short == tall) portrait else RemoteViews(render(c, data, short), portrait)
                    manager.updateAppWidget(id, views)
                }
            }
        }

        @JvmStatic
        @JvmOverloads
        @Suppress("UNCHECKED_CAST")
        fun render(c: Context, data: Map<String, Any>, maxRows: Int = 3): RemoteViews {
            val panel = RemoteViews(c.packageName, R.layout.day_widget)
            val rows = data["rows"] as List<Map<String, String>>
            val day = data["day"] as String
            panel.setTextViewText(R.id.day_header, data["title"] as String)
            val locale = Locale.forLanguageTag(data["language"] as? String ?: "en")
            val date = SimpleDateFormat("yyyy-MM-dd", Locale.US).parse(day)
            val normalText = c.resources.configuration.fontScale <= 1.3f
            if (date != null && normalText) {
                val pattern = DateFormat.getBestDateTimePattern(locale, "dMMM")
                panel.setTextViewText(R.id.day_date, SimpleDateFormat(pattern, locale).format(date))
                panel.setOnClickPendingIntent(R.id.day_date, open(c, "day"))
                panel.setViewVisibility(R.id.day_date, View.VISIBLE)
            } else {
                panel.setViewVisibility(R.id.day_date, View.GONE)
            }
            panel.setContentDescription(R.id.day_add, data["add"] as String)
            panel.setOnClickPendingIntent(R.id.day_header, open(c, "day"))
            panel.setOnClickPendingIntent(R.id.day_add, open(c, "add"))
            panel.setOnClickPendingIntent(R.id.day_empty, open(c, "day"))
            panel.setTextViewText(R.id.day_empty, data["empty"] as String)
            panel.setViewVisibility(R.id.day_empty, if (rows.isEmpty()) View.VISIBLE else View.GONE)
            panel.removeAllViews(R.id.day_rows)
            for (task in rows.take(maxRows.coerceIn(1, MAX_ROWS))) {
                val id = task.getValue("id")
                val title = task.getValue("title")
                val row = RemoteViews(c.packageName, R.layout.day_row)
                row.setTextViewText(R.id.day_task, title)
                row.setContentDescription(R.id.day_finish, "${data["finish"]} $title")
                row.setContentDescription(R.id.day_star, data["important"] as String)
                row.setViewVisibility(R.id.day_star, if (task["important"] == "true") View.VISIBLE else View.GONE)
                val detail = open(c, "task/$id")
                row.setOnClickPendingIntent(R.id.day_task, detail)
                row.setOnClickPendingIntent(R.id.day_star, detail)
                task["time"]?.let { time ->
                    row.setContentDescription(R.id.day_task, "$title, $time")
                    if (normalText) {
                        row.setTextViewText(R.id.day_time, time)
                        row.setOnClickPendingIntent(R.id.day_time, detail)
                        row.setViewVisibility(R.id.day_time, View.VISIBLE)
                    }
                }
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
