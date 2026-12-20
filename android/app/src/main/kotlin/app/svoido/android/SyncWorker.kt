package app.svoido.android

import android.content.Context
import android.os.Handler
import android.os.Looper
import androidx.work.Worker
import androidx.work.WorkerParameters
import com.yandex.authsdk.YandexAuthOptions
import io.flutter.FlutterInjector
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.embedding.engine.dart.DartExecutor
import io.flutter.plugin.common.MethodChannel
import java.util.concurrent.CountDownLatch
import java.util.concurrent.TimeUnit

class SyncWorker(context: Context, parameters: WorkerParameters) : Worker(context, parameters) {
    private val main = Handler(Looper.getMainLooper())
    private val done = CountDownLatch(1)
    @Volatile private var outcome = "network"
    private var engine: FlutterEngine? = null

    override fun doWork(): Result {
        val backup = inputData.getString("backup")
        if (backup != null) {
            if (!LocalBackups.enabled(applicationContext, backup)) return Result.success()
            val result = localWork(backup)
            if (outcome != "ok") LocalBackups.failure(applicationContext, backup)
            return result
        }
        if (inputData.getBoolean("widget", false)) return localWork(null)
        val owner = inputData.getString("owner") ?: return Result.failure()
        val context = applicationContext
        if (!SyncSchedule.enabled(context, owner)) return Result.success()
        if (!SyncSchedule.running.compareAndSet(false, true)) return Result.retry()
        try {
            val client = YandexAuthOptions(context).clientId
            val service = YandexService(AccountVault(context, "svoido.yandex.v1"), client)
            val status = service.status()
            if (client == "disabled" || status["account"] != owner) {
                SyncSchedule.record(context, owner, "expired")
                return Result.success()
            }
            SyncSchedule.network(context)
            main.post {
                if (isStopped || done.count == 0L) return@post
                try {
                    val loader = FlutterInjector.instance().flutterLoader()
                    loader.startInitialization(context)
                    loader.ensureInitializationComplete(context, null)
                    val flutter = FlutterEngine(context)
                    engine = flutter
                    MethodChannel(flutter.dartExecutor.binaryMessenger, "app.svoido.android/yandex")
                        .setMethodCallHandler { call, reply ->
                            when (call.method) {
                                "start" -> reply.success(owner)
                                "complete" -> {
                                    outcome = call.arguments as? String ?: "invalid"
                                    reply.success(null)
                                    done.countDown()
                                }
                                "alarms" -> {
                                    try {
                                        Reminders(context).sync(call.arguments<List<Map<String,String>>>()!!)
                                        reply.success(null)
                                    } catch (_: Exception) { reply.error("alarms", null, null) }
                                }
                                "listPackets", "readPacket", "putPacket" -> YandexAccount.worker.execute {
                                    try {
                                        if (isStopped || !SyncSchedule.enabled(context, owner) ||
                                            call.argument<String>("account") != owner) throw AccountError("disabled")
                                        service.network = SyncSchedule.network(context)
                                        val result = service.packet(call.method, owner, call.argument("file"), call.argument("body"))
                                        main.post { if (done.count != 0L) reply.success(result) }
                                    } catch (e: Exception) {
                                        val reason = (e as? AccountError)?.code ?: "storage"
                                        main.post { if (done.count != 0L) reply.error(reason, null, null) }
                                    }
                                }
                                else -> reply.notImplemented()
                            }
                        }
                    flutter.dartExecutor.executeDartEntrypoint(
                        DartExecutor.DartEntrypoint(loader.findAppBundlePath(), "backgroundSync"))
                } catch (_: Exception) { done.countDown() }
            }
            done.await(8, TimeUnit.MINUTES)
        } catch (e: AccountError) {
            outcome = e.code
        } catch (_: InterruptedException) {
            return Result.retry()
        } catch (_: Exception) {
            outcome = "storage"
        } finally {
            done.countDown()
            main.post {
                try { engine?.destroy() } finally {
                    SyncSchedule.running.set(false)
                    DayWidget.schedule(context)
                    MainActivity.refreshWorkspace()
                }
            }
        }
        SyncSchedule.record(context, owner, outcome)
        return if (outcome in setOf("network", "unavailable", "rate", "busy") && runAttemptCount < 3)
            Result.retry() else Result.success()
    }

    // Local work is independent of account state, connectivity and the disk sync lock.
    private fun localWork(backup: String?): Result {
        val context = applicationContext
        main.post {
            if (isStopped || done.count == 0L) return@post
            try {
                val loader = FlutterInjector.instance().flutterLoader()
                loader.startInitialization(context)
                loader.ensureInitializationComplete(context, null)
                val flutter = FlutterEngine(context)
                engine = flutter
                if (backup != null) {
                    MethodChannel(flutter.dartExecutor.binaryMessenger, "app.svoido.android/backups")
                        .setMethodCallHandler { call, reply ->
                            when (call.method) {
                                "save" -> LocalBackups.save(context, backup, call.arguments as ByteArray, reply)
                                "complete" -> {
                                    outcome = call.arguments as? String ?: "invalid"
                                    reply.success(null)
                                    done.countDown()
                                }
                                else -> reply.notImplemented()
                            }
                        }
                    flutter.dartExecutor.executeDartEntrypoint(
                        DartExecutor.DartEntrypoint(loader.findAppBundlePath(), "backgroundBackup"))
                    return@post
                }
                MethodChannel(flutter.dartExecutor.binaryMessenger, "app.svoido.android/day")
                    .setMethodCallHandler { call, reply ->
                        try {
                            when (call.method) {
                                "start" -> reply.success(mapOf("id" to inputData.getString("id").orEmpty(), "day" to inputData.getString("day").orEmpty(), "panels" to PlannerWidget.installed(context).toString()))
                                "panels" -> reply.success(PlannerWidget.configs(context))
                                "publishPanels" -> {
                                    PlannerWidget.publish(context, call.arguments<Map<String, Map<String, Any>>>()!!)
                                    reply.success(null)
                                }
                                "dayPanel" -> {
                                    DayWidget.publish(context, call.arguments<Map<String, Any>>()!!)
                                    reply.success(null)
                                }
                                "alarms" -> {
                                    Reminders(context).sync(call.arguments<List<Map<String,String>>>()!!)
                                    reply.success(null)
                                }
                                "complete" -> {
                                    outcome = call.arguments as? String ?: "invalid"
                                    reply.success(null)
                                    done.countDown()
                                }
                                else -> reply.notImplemented()
                            }
                        } catch (_: Exception) { reply.error("widget", null, null) }
                    }
                flutter.dartExecutor.executeDartEntrypoint(
                    DartExecutor.DartEntrypoint(loader.findAppBundlePath(), "backgroundDay"))
            } catch (_: Exception) { done.countDown() }
        }
        try {
            done.await(1, TimeUnit.MINUTES)
        } catch (_: InterruptedException) {
            return Result.retry()
        } finally {
            done.countDown()
            main.post {
                try { engine?.destroy() } finally { if (backup == null) MainActivity.refreshWorkspace() }
            }
        }
        return if (outcome != "ok" && runAttemptCount < 2) Result.retry() else Result.success()
    }

    override fun onStopped() { done.countDown() }
}
