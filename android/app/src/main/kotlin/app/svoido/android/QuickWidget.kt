package app.svoido.android

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.widget.RemoteViews

/** Static launcher. No periodic updates, database reads or background engine. */
class QuickWidget : AppWidgetProvider() {
    override fun onUpdate(context: Context, manager: AppWidgetManager, ids: IntArray) {
        for (id in ids) {
            val views = RemoteViews(context.packageName, R.layout.quick_widget)
            val intent = Intent(context, MainActivity::class.java)
                .setAction(ACTION)
                .putExtra(AppWidgetManager.EXTRA_APPWIDGET_ID, id)
                .addFlags(Intent.FLAG_ACTIVITY_CLEAR_TOP or Intent.FLAG_ACTIVITY_SINGLE_TOP)
            views.setOnClickPendingIntent(R.id.quick_add, PendingIntent.getActivity(
                context, id, intent, PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT
            ))
            manager.updateAppWidget(id, views)
        }
    }

    override fun onDeleted(context: Context, ids: IntArray) {
        val prefs = context.getSharedPreferences(PREFS, Context.MODE_PRIVATE).edit()
        for (id in ids) prefs.remove(id.toString())
        prefs.apply()
    }

    companion object {
        const val ACTION = "app.svoido.android.QUICK"
        const val PREFS = "quick_widgets"
        fun targets(context: Context): Map<String, String> {
            val prefs = context.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
            return AppWidgetManager.getInstance(context)
                .getAppWidgetIds(ComponentName(context, QuickWidget::class.java))
                .associate { it.toString() to prefs.getString(it.toString(), "").orEmpty() }
        }
    }
}
