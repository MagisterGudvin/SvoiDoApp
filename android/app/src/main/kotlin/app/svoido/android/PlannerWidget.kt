package app.svoido.android

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.content.res.Configuration
import android.graphics.Color
import android.os.Bundle
import android.os.SystemClock
import android.util.TypedValue
import android.view.View
import android.widget.RemoteViews
import org.json.JSONObject

class ListWidget : PlannerWidget()
class WeekWidget : PlannerWidget()
class FocusWidget : PlannerWidget()

open class PlannerWidget : AppWidgetProvider() {
    override fun onUpdate(c: Context, m: AppWidgetManager, ids: IntArray) {
        ids.forEach { signatures.remove(it) }
        if (this is FocusWidget) focus(c) else DayWidget.schedule(c)
    }

    override fun onAppWidgetOptionsChanged(c: Context, m: AppWidgetManager, id: Int, options: Bundle) {
        onUpdate(c, m, intArrayOf(id))
    }

    override fun onDeleted(c: Context, ids: IntArray) {
        val edit = prefs(c).edit()
        ids.forEach { signatures.remove(it); edit.remove(it.toString()) }
        edit.apply()
    }

    companion object {
        private fun prefs(c: Context) = c.getSharedPreferences("planner_widgets", Context.MODE_PRIVATE)
        private val signatures = mutableMapOf<Int, String>()
        private fun ids(c: Context, type: Class<*>) =
            AppWidgetManager.getInstance(c).getAppWidgetIds(ComponentName(c, type))
        fun installed(c: Context) = ids(c, ListWidget::class.java).isNotEmpty() ||
            ids(c, WeekWidget::class.java).isNotEmpty()
        fun configs(c: Context): Map<String, String> {
            val result = mutableMapOf<String, String>()
            for ((type, name) in listOf(ListWidget::class.java to "list",
                    WeekWidget::class.java to "week", FocusWidget::class.java to "focus")) {
                for (id in ids(c, type)) {
                    val key = id.toString()
                    val config = JSONObject(prefs(c).getString(key, "{}") ?: "{}")
                    result[key] = config.put("kind", name).toString()
                }
            }
            return result
        }
        fun configure(c: Context, id: String, config: String) {
            val old = JSONObject(requireNotNull(configs(c)[id]))
            val next = JSONObject(config).put("kind", old.getString("kind"))
            prefs(c).edit().putString(id, next.toString()).apply()
            signatures.remove(id.toInt())
            if (next.getString("kind") == "focus") focus(c)
            else {
                // Invalidate private or previously selected content before the next database read.
                update(c, id.toInt(), next, c.getString(R.string.day_start), emptyList(), "panel/$id")
                DayWidget.schedule(c)
            }
        }
        private fun open(c: Context, path: String): PendingIntent {
            val intent = Intent(c, MainActivity::class.java).putExtra(DayWidget.NAV, path)
                .setAction("app.svoido.android.PANEL.$path")
                .addFlags(Intent.FLAG_ACTIVITY_CLEAR_TOP or Intent.FLAG_ACTIVITY_SINGLE_TOP)
            return PendingIntent.getActivity(c, 0, intent, PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE)
        }
        @Suppress("UNCHECKED_CAST")
        fun publish(c: Context, data: Map<String, Map<String, Any>>) {
            val current = configs(c)
            for ((key, panel) in data) {
                val config = current[key] ?: continue
                if (config != panel["config"]) continue
                val id = key.toInt()
                val signature = panel.toString() + c.resources.configuration.uiMode
                if (signatures[id] == signature) continue
                update(c, id, JSONObject(config), panel["title"] as String,
                    panel["rows"] as List<Map<String, String>>, panel["path"] as String)
                signatures[id] = signature
            }
        }
        fun focus(c: Context) {
            if (ids(c, FocusWidget::class.java).isEmpty()) return
            val timer = FocusTimer(c)
            val state = timer.run("state")
            val task = state["id"] as? String
            for ((key, raw) in configs(c)) {
                val cfg = JSONObject(raw)
                if (cfg.getString("kind") != "focus") continue
                val path = if (task == null) "day" else "focus/$task"
                val title = when {
                    task == null -> c.getString(R.string.focus_empty)
                    cfg.optBoolean("hidden") -> c.getString(R.string.focus_name)
                    else -> timer.title().ifBlank { c.getString(R.string.focus_name) }
                }
                val status = when {
                    task == null -> R.string.focus_widget
                    state["running"] == true -> R.string.focus_running
                    state["length"] != 0L && state["elapsed"] == state["length"] -> R.string.focus_done
                    else -> R.string.focus_paused
                }
                update(c, key.toInt(), cfg, c.getString(status), listOf(mapOf("text" to title)), path, timer, state)
            }
        }
        private fun update(c: Context, id: Int, cfg: JSONObject, header: String,
                lines: List<Map<String, String>>, path: String, timer: FocusTimer? = null,
                state: Map<String, Any> = emptyMap()) {
            val m = AppWidgetManager.getInstance(c)
            val options = m.getAppWidgetOptions(id)
            val tall = options.getInt(AppWidgetManager.OPTION_APPWIDGET_MAX_HEIGHT, 220)
            val short = options.getInt(AppWidgetManager.OPTION_APPWIDGET_MIN_HEIGHT, tall)
            fun layout(height: Int) = render(c, id, cfg, header, lines, path, height, timer, state)
            val portrait = layout(tall)
            val views = if (short in 1 until tall && timer == null) {
                RemoteViews(layout(short), portrait)
            } else portrait
            m.updateAppWidget(id, views)
        }

        @JvmStatic
        fun render(c: Context, id: Int, cfg: JSONObject, header: String,
                lines: List<Map<String, String>>, path: String, height: Int, timer: FocusTimer?,
                state: Map<String, Any>): RemoteViews {
            val dark = when (cfg.optString("theme")) {
                "dark" -> true
                "light" -> false
                else -> c.resources.configuration.uiMode and Configuration.UI_MODE_NIGHT_MASK == Configuration.UI_MODE_NIGHT_YES
            }
            val color = if (dark) Color.WHITE else Color.rgb(21, 33, 55)
            val accent = if (cfg.optBoolean("green")) {
                if (dark) Color.rgb(107, 238, 191) else Color.rgb(0, 100, 72)
            } else if (dark) Color.rgb(155, 201, 255) else Color.rgb(22, 76, 182)
            val alpha = cfg.optInt("opacity", 100).coerceIn(55, 100) * 255 / 100
            val panel = RemoteViews(c.packageName, R.layout.planner_panel)
            panel.setInt(R.id.panel_root, "setBackgroundColor",
                if (dark) Color.argb(alpha, 19, 30, 50) else Color.argb(alpha, 247, 250, 255))
            panel.setOnClickPendingIntent(R.id.panel_root, open(c, path))
            panel.setOnClickPendingIntent(R.id.panel_gear, open(c, "panel/$id"))
            panel.setTextColor(R.id.panel_header, accent)
            panel.setTextColor(R.id.panel_gear, color)
            panel.setTextViewText(R.id.panel_header, if (cfg.optBoolean("header", true)) header else "")
            panel.removeAllViews(R.id.panel_content)
            val font = cfg.optInt("font", 14).coerceIn(12, 20)
            // RemoteViews divides the remaining height equally between visible rows.
            val lineHeight = kotlin.math.ceil((font + 5) * c.resources.configuration.fontScale).toInt()
            val rowHeight = if (cfg.optBoolean("compact")) maxOf(24, lineHeight) else maxOf(48, lineHeight)
            val capacity = ((height - 48) / rowHeight).coerceIn(1, 7)
            val count = if (cfg.getString("kind") == "week") 7 else minOf(capacity, cfg.optInt("rows", 5).coerceIn(1, 7))
            val small = cfg.getString("kind") == "week" &&
                height - 48 < lineHeight * 7
            val visible = if (small) lines.chunked(3).map { group ->
                mapOf("text" to group.joinToString("    ") { it["short"].orEmpty() })
            } else lines.take(count)
            for (line in visible) {
                val row = RemoteViews(c.packageName, R.layout.planner_line)
                row.setTextViewText(R.id.panel_line, line["text"])
                row.setTextColor(R.id.panel_line, if (line["accent"]=="1") accent else color)
                row.setTextViewTextSize(R.id.panel_line, TypedValue.COMPLEX_UNIT_SP, if (small) 12f else font.toFloat())
                row.setOnClickPendingIntent(R.id.panel_line, open(c, line["path"] ?: path))
                panel.addView(R.id.panel_content, row)
            }
            val active = timer != null && state.isNotEmpty()
            panel.setViewVisibility(R.id.panel_clock, if (active) View.VISIBLE else View.GONE)
            if (timer != null && active) {
                val elapsed = state["elapsed"] as Long
                val length = state["length"] as Long
                val running = state["running"] == true
                val finished = length > 0 && elapsed >= length
                panel.setChronometerCountDown(R.id.panel_elapsed, length > 0)
                panel.setChronometer(R.id.panel_elapsed, SystemClock.elapsedRealtime() + length - elapsed, null, running)
                panel.setTextColor(R.id.panel_elapsed, color)
                panel.setTextColor(R.id.panel_pause, accent)
                panel.setTextColor(R.id.panel_stop, color)
                panel.setViewVisibility(R.id.panel_pause, if (finished) View.GONE else View.VISIBLE)
                panel.setTextViewText(R.id.panel_pause, if (running) "Ⅱ" else "▶")
                panel.setContentDescription(R.id.panel_pause, c.getString(if (running) R.string.focus_pause else R.string.focus_resume))
                panel.setOnClickPendingIntent(R.id.panel_pause, timer.action(if (running) "pause" else "resume"))
                panel.setOnClickPendingIntent(R.id.panel_stop, timer.action("stop"))
            }
            return panel
        }
    }
}
