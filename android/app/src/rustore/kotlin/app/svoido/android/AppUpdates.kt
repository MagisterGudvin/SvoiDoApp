package app.svoido.android

import android.app.Activity
import android.content.ActivityNotFoundException
import android.content.Intent
import android.net.Uri
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel

class AppUpdates(private val activity: Activity, @Suppress("UNUSED_PARAMETER") channel: MethodChannel) :
    MethodChannel.MethodCallHandler {
    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        if (call.method != "check") return result.notImplemented()
        if (call.arguments != true) return result.success(null)
        val page = Uri.parse("https://www.rustore.ru/catalog/app/${activity.packageName}")
        try {
            activity.startActivity(Intent(Intent.ACTION_VIEW, page))
            result.success(mapOf("storeOpened" to true))
        } catch (_: ActivityNotFoundException) {
            result.error("store", null, null)
        } catch (_: SecurityException) {
            result.error("store", null, null)
        }
    }
}
