package app.svoido.android

import android.Manifest
import android.content.Intent
import android.content.pm.PackageManager
import android.os.Build
import android.view.accessibility.AccessibilityManager
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    companion object {
        private var foreground = java.lang.ref.WeakReference<MainActivity>(null)
        fun refreshWorkspace() {
            foreground.get()?.bridge?.invokeMethod("workspaceChanged", null)
        }
    }

    override fun onDestroy() {
        if (foreground.get() === this) foreground.clear()
        if (FocusTimer.listener === focusBridge) FocusTimer.listener = null
        account.destroy()
        super.onDestroy()
    }

    private val account by lazy { YandexAccount(this) }
    private val backups by lazy { LocalBackups(this) }
    private val documents by lazy { Documents(this) }
    private val picker by lazy { WallpaperPicker(this) }

    @Deprecated("FlutterActivity result bridge")
    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        if (requestCode == WallpaperPicker.REQUEST) picker.finish(resultCode, data)
        else if (requestCode == LocalBackups.REQUEST) backups.finish(resultCode, data)
        else if (requestCode == Documents.REQUEST) documents.finish(resultCode, data)
        else if (account.accepts(requestCode)) account.finish(resultCode, data)
        else super.onActivityResult(requestCode, resultCode, data)
    }

    private var focusBridge: MethodChannel? = null
    private val reminders by lazy { Reminders(this) }
    private var request: MethodChannel.Result? = null
    private var bridge: MethodChannel? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        val input = getSharedPreferences("input", MODE_PRIVATE)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "app.svoido.android/input")
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "times" -> result.success(input.getString("times", null)?.split(",")?.map { it.toInt() })
                    "setTimes" -> {
                        val minutes = call.arguments<List<Int>>().orEmpty()
                        if (minutes.size != 4 || minutes.any { it !in 0..1439 }) result.error("time", null, null)
                        else {
                            input.edit().putString("times", minutes.joinToString(",")).apply()
                            result.success(null)
                        }
                    }
                    "widgets" -> result.success(QuickWidget.targets(this))
                    "setWidget" -> {
                        val id = call.argument<String>("id")
                        if (id == null || id !in QuickWidget.targets(this)) result.error("missing", null, null)
                        else {
                            getSharedPreferences(QuickWidget.PREFS, MODE_PRIVATE).edit()
                                .putString(id, call.argument<String>("list")).apply()
                            result.success(null)
                        }
                    }
                    "dismissed" -> result.success(input.getString("dismissed", ""))
                    "readTabs" -> result.success(input.getString("tabs", null))
                    "writeTabs" -> {
                        input.edit().putString("tabs", call.arguments as String).apply()
                        result.success(null)
                    }
                    "dismiss" -> {
                        input.edit().putString("dismissed", call.arguments as String).apply()
                        result.success(null)
                    }
                    "read" -> result.success(input.getBoolean(call.arguments as String, call.arguments != "review"))
                    "smart", "keepList", "review" -> {
                        input.edit().putBoolean(call.method, call.arguments == true).apply()
                        result.success(null)
                    }
                    else -> result.notImplemented()
                }
            }
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "app.svoido.android/backups")
            .setMethodCallHandler(backups)
        val timer = FocusTimer(applicationContext)
        focusBridge = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "app.svoido.android/focus")
        FocusTimer.listener = focusBridge
        focusBridge?.setMethodCallHandler { call, result ->
            try {
                result.success(timer.run(call.method, call.argument<String>("id").orEmpty(),
                    call.argument<Int>("minutes") ?: 0, call.argument<String>("title").orEmpty()))
            } catch (_: Exception) { result.error("focus", null, null) }
        }
        val updates = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "app.svoido.android/updates")
        updates.setMethodCallHandler(AppUpdates(this, updates))
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "app.svoido.android/accessibility")
            .setMethodCallHandler { call, result ->
                if (call.method != "timeout") {
                    result.notImplemented()
                } else {
                    val minimum = call.arguments as Int
                    val flags = AccessibilityManager.FLAG_CONTENT_CONTROLS or
                        AccessibilityManager.FLAG_CONTENT_TEXT or AccessibilityManager.FLAG_CONTENT_ICONS
                    val manager = getSystemService(AccessibilityManager::class.java)
                    result.success(if (Build.VERSION.SDK_INT >= 29 && manager != null)
                        manager.getRecommendedTimeoutMillis(minimum, flags) else minimum)
                }
            }
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "app.svoido.android/files")
            .setMethodCallHandler(documents)
        foreground = java.lang.ref.WeakReference(this)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "app.svoido.android/yandex")
            .setMethodCallHandler(account)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "app.svoido.android/wallpaper")
            .setMethodCallHandler { call, result ->
                if (call.method == "pick") picker.choose(call.arguments == "files", result)
                else result.notImplemented()
            }
        bridge = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "app.svoido.android/reminders")
        bridge?.setMethodCallHandler { call, result ->
            try {
                when (call.method) {
                    "taskEntry" -> {
                        if (intent.action == QuickWidget.ACTION) {
                            intent.action = null
                            val id = intent.getIntExtra(android.appwidget.AppWidgetManager.EXTRA_APPWIDGET_ID, -1)
                            val list = QuickWidget.targets(this)[id.toString()]
                            if (list == null || intent.flags and Intent.FLAG_ACTIVITY_LAUNCHED_FROM_HISTORY != 0)
                                result.success(null)
                            else result.success(mapOf("kind" to "quick", "list" to list))
                        } else result.success(TaskEntry.consume(intent))
                    }
                    "dayDestination" -> {
                        val target = intent.getStringExtra(DayWidget.NAV)
                        intent.removeExtra(DayWidget.NAV)
                        result.success(target)
                    }
                    "panels" -> result.success(PlannerWidget.configs(this))
                    "setPanel" -> {
                        PlannerWidget.configure(this, requireNotNull(call.argument<String>("id")), requireNotNull(call.argument<String>("config")))
                        result.success(null)
                    }
                    "publishPanels" -> {
                        PlannerWidget.publish(this, call.arguments<Map<String, Map<String, Any>>>()!!)
                        result.success(null)
                    }
                    "dayInstalled" -> result.success(DayWidget.installed(this))
                    "dayPanel" -> {
                        DayWidget.publish(this, call.arguments<Map<String, Any>>()!!)
                        result.success(null)
                    }
                    "permission" -> {
                        if (Build.VERSION.SDK_INT >= 33 &&
                            checkSelfPermission(Manifest.permission.POST_NOTIFICATIONS) != PackageManager.PERMISSION_GRANTED &&
                            request == null) {
                            request = result
                            requestPermissions(arrayOf(Manifest.permission.POST_NOTIFICATIONS), 81)
                        } else result.success(reminders.enabled())
                    }
                    "sync" -> {
                        reminders.sync(call.arguments<List<Map<String, String>>>() ?: emptyList())
                        result.success(null)
                    }
                    "consume" -> result.success(reminders.consume(intent))
                    "restore" -> {
                        reminders.restore()
                        result.success(null)
                    }
                    else -> result.notImplemented()
                }
            } catch (_: Exception) {
                result.error("reminders", "Android reminder operation failed", null)
            }
        }
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        setIntent(intent)
        if (intent.action == QuickWidget.ACTION || TaskEntry.accepts(intent) || intent.hasExtra("alarmId") || intent.hasExtra(DayWidget.NAV)) bridge?.invokeMethod("incoming", null)
    }

    override fun onRequestPermissionsResult(code: Int, permissions: Array<out String>, results: IntArray) {
        super.onRequestPermissionsResult(code, permissions, results)
        if (code == 81) {
            request?.success(reminders.enabled())
            request = null
        }
    }
}
