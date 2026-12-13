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
        const val REQUEST = 4812
        private val worker = Executors.newSingleThreadExecutor()
    }

    private val options by lazy { YandexAuthOptions(activity.applicationContext) }
    private val contract by lazy { YandexAuthSdk.create(options).contract }
    private val service by lazy {
        YandexService(AccountVault(activity.applicationContext, "svoido.yandex.v1"), options.clientId)
    }
    private var login: MethodChannel.Result? = null

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        try {
            when {
                login != null -> result.error("busy", null, null)
                call.method == "disconnect" -> run(result) { service.disconnect() }
                options.clientId == "disabled" -> result.success(mapOf("state" to "disabled"))
                call.method == "status" -> run(result) { service.status() }
                call.method == "checkDisk" -> run(result) { service.checkDisk() }
                call.method in setOf("listPackets", "readPacket", "putPacket") -> run(result) {
                    service.packet(call.method, call.argument("account"), call.argument("file"), call.argument("body"))
                }
                call.method == "connect" -> {
                    val intent = contract.createIntent(activity, YandexAuthLoginOptions())
                    login = result
                    activity.startActivityForResult(intent, REQUEST)
                }
                else -> result.notImplemented()
            }
        } catch (_: Exception) {
            login = null
            result.error("unavailable", null, null)
        }
    }

    fun finish(code: Int, data: Intent?) {
        val result = login ?: return
        login = null
        try {
            when (val response = contract.parseResult(code, data)) {
                is YandexAuthResult.Success -> run(result) {
                    service.connect(response.token.value, response.token.expiresIn)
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
                activity.runOnUiThread { result.error(reason, null, null) }
            }
        }
    }
}
