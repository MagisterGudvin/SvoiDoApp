package app.svoido.android

import android.app.Activity
import android.content.Intent
import com.yandex.authsdk.YandexAuthLoginOptions
import com.yandex.authsdk.YandexAuthOptions
import com.yandex.authsdk.YandexAuthResult
import com.yandex.authsdk.YandexAuthSdk
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.util.concurrent.Executors

class YandexAccount(private val activity: Activity) : MethodChannel.MethodCallHandler {
    companion object {
        private var nextRequest = 5000
        internal val worker = Executors.newSingleThreadExecutor()
    }

    private val options by lazy { YandexAuthOptions(activity.applicationContext) }
    private val contract by lazy { YandexAuthSdk.create(options).contract }
    private val service by lazy {
        YandexService(AccountVault(activity.applicationContext, "svoido.yandex.v1"), options.clientId)
    }
    private var manual = false
    fun release() {
        if (manual) SyncSchedule.running.set(false)
        manual = false
    }

    private fun decorated(state: Map<String,String>): Map<String,String> {
        val owner = state["account"] ?: return state
        return state + SyncSchedule.settings(activity, owner)
    }

    private var login: MethodChannel.Result? = null
    private var request = 0
    private val handler = android.os.Handler(android.os.Looper.getMainLooper())
    private val deadline = Runnable {
        takeLogin()?.error("timeout", null, null)
    }

    fun accepts(code: Int) = login != null && code == request

    private fun takeLogin(): MethodChannel.Result? {
        handler.removeCallbacks(deadline)
        val pending = login
        login = null
        return pending
    }

    fun destroy() {
        takeLogin()?.error("cancelled", null, null)
        release()
    }

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        try {
            when {
                login != null -> result.error("busy", null, null)
                call.method == "disconnect" -> run(result) {
                    try { SyncSchedule.disable(activity) } finally { service.disconnect() }
                    service.status()
                }
                call.method == "successAt" -> result.success(SyncSchedule.successAt(activity))
                call.method == "release" -> {
                    val success = manual && call.arguments == true
                    release()
                    if (success) SyncSchedule.markSuccess(activity)
                    result.success(null)
                }
                call.method == "acquire" -> {
                    if (SyncSchedule.running.compareAndSet(false, true)) {
                        manual = true
                        result.success(true)
                    } else result.error("busy", null, null)
                }
                call.method == "schedule" -> run(result) {
                    val status = service.status()
                    val account = status["account"] ?: throw AccountError("expired")
                    if (account != call.argument<String>("account")) throw AccountError("wrongAccount")
                    SyncSchedule.configure(activity, account, call.argument<Boolean>("automatic") == true,
                        call.argument<Boolean>("wifi") != false)
                    decorated(status)
                }
                options.clientId == "disabled" -> result.success(mapOf("state" to "disabled"))
                call.method == "status" -> run(result) { decorated(service.status()) }
                call.method == "photo" -> run(result) {
                    service.photo(call.argument("account"), call.argument("avatar"), YandexApi::portrait)
                }
                call.method == "refreshProfile" -> run(result) {
                    decorated(service.refresh(call.argument("account")))
                }
                call.method == "checkDisk" -> run(result) { decorated(service.checkDisk()) }
                call.method in setOf("listPackets", "readPacket", "putPacket") -> run(result) {
                    service.network = SyncSchedule.network(activity)
                    service.packet(call.method, call.argument("account"), call.argument("file"), call.argument("body"))
                }
                call.method == "connect" -> {
                    val intent = contract.createIntent(activity, YandexAuthLoginOptions())
                    login = result
                    request = nextRequest
                    nextRequest = if (request >= 32000) 5000 else request + 1
                    activity.startActivityForResult(intent, request)
                    handler.postDelayed(deadline, 180000L)
                }
                else -> result.notImplemented()
            }
        } catch (_: Exception) {
            takeLogin()
            result.error("unavailable", null, null)
        }
    }

    fun finish(code: Int, data: Intent?) {
        val result = takeLogin() ?: return
        try {
            when (val response = contract.parseResult(code, data)) {
                is YandexAuthResult.Success -> run(result) {
                    decorated(service.connect(response.token.value, response.token.expiresIn))
                }
                is YandexAuthResult.Cancelled -> result.error("cancelled", null, null)
                else -> result.error("unavailable", null, null)
            }
        } catch (_: Exception) {
            result.error("unavailable", null, null)
        }
    }

    private fun run(result: MethodChannel.Result, action: () -> Map<String, String>) {
        worker.execute {
            try {
                val state = action()
                activity.runOnUiThread { result.success(state) }
            } catch (e: Exception) {
                val reason = (e as? AccountError)?.code ?: "storage"
                activity.runOnUiThread { result.error(reason, null, (e as? AccountError)?.status) }
            }
        }
    }
}
