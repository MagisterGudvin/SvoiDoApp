package app.svoido.android

import android.app.Activity
import android.content.Intent
import android.content.pm.ApplicationInfo
import android.content.pm.PackageInfo
import android.content.pm.PackageManager
import android.net.ConnectivityManager
import android.net.Uri
import android.os.Build
import android.provider.Settings
import androidx.core.content.FileProvider
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import org.json.JSONArray
import java.io.File
import java.io.IOException
import java.io.OutputStream
import java.net.URL
import java.security.MessageDigest
import java.util.concurrent.Executors
import javax.net.ssl.HttpsURLConnection

private const val REPO = "MagisterGudvin/SvoiDoApp"
private const val MAX_APK = 200_000_000L
private val versionTag = Regex("""v(\d+\.\d+\.\d+)(-beta\.(\d+))?""")

data class ReleaseApk(val version: String, val code: Long, val url: String, val size: Long, val hash: String)

fun latestApk(releases: JSONArray, installed: Long): ReleaseApk? {
    var best: ReleaseApk? = null
    for (i in 0 until releases.length()) {
        val item = releases.optJSONObject(i) ?: continue
        if (item.optBoolean("draft", true)) continue
        val tag = item.optString("tag_name")
        val match = versionTag.matchEntire(tag) ?: continue
        val version = match.groupValues[1]
        val beta = match.groupValues[3]
        val assets = item.optJSONArray("assets") ?: continue
        for (j in 0 until assets.length()) {
            val asset = assets.optJSONObject(j) ?: continue
            val name = asset.optString("name")
            val code = name.removePrefix("SvoiDo-$version-").substringBefore('-')
                .substringBefore('.').toLongOrNull() ?: continue
            if (code <= (best?.code ?: installed) || code > 2100000000L) continue
            val suffix = if (beta.isEmpty()) "" else "-beta"
            if (beta.isNotEmpty() && beta != code.toString()) continue
            if (name != "SvoiDo-$version-$code$suffix.apk" || asset.optString("state") != "uploaded") continue
            val url = "https://github.com/$REPO/releases/download/$tag/$name"
            if (asset.optString("browser_download_url") != url) continue
            val size = asset.optLong("size")
            val digest = asset.optString("digest")
            if (size !in 1..MAX_APK || !digest.matches(Regex("sha256:[a-f0-9]{64}"))) continue
            best = ReleaseApk(version, code, url, size, digest.substringAfter(':'))
        }
    }
    return best
}

@Suppress("DEPRECATION")
private fun PackageInfo.code() = if (Build.VERSION.SDK_INT >= 28) longVersionCode else versionCode.toLong()

@Suppress("DEPRECATION")
private fun PackageInfo.signers() = if (Build.VERSION.SDK_INT >= 28)
    signingInfo?.apkContentsSigners?.toSet().orEmpty() else signatures?.toSet().orEmpty()

@Suppress("DEPRECATION")
fun validUpdate(current: PackageInfo, next: PackageInfo, release: ReleaseApk): Boolean =
    next.packageName == current.packageName && next.code() > current.code() &&
        next.code() == release.code && next.versionName == release.version &&
        current.signers().isNotEmpty() && current.signers() == next.signers()

class AppUpdates(private val activity: Activity, private val channel: MethodChannel) : MethodChannel.MethodCallHandler {
    companion object {
        private val worker = Executors.newSingleThreadExecutor()
    }

    private val pm get() = activity.packageManager
    private val folder get() = File(activity.cacheDir, "updates")
    private var offer: ReleaseApk? = null

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        worker.execute {
            try {
                val value = when (call.method) {
                    "check" -> checkRelease(call.arguments == true)
                    "download" -> { prepare(requireNotNull(offer), call.arguments == true); true }
                    "install" -> {
                        val release = requireNotNull(offer)
                        val file = fileFor(release)
                        require(verified(file, release))
                        file
                    }
                    else -> throw IllegalArgumentException()
                }
                activity.runOnUiThread {
                    if (value is File) openInstaller(value, result) else result.success(value)
                }
            } catch (_: SecurityException) {
                result.error("signature", "APK rejected", null)
            } catch (_: Exception) {
                result.error("update", "Update unavailable", null)
            }
        }
    }

    @Suppress("DEPRECATION")
    private val flags get() = if (Build.VERSION.SDK_INT >= 28)
        PackageManager.GET_SIGNING_CERTIFICATES else PackageManager.GET_SIGNATURES

    private fun checkRelease(manual: Boolean): Map<String, Any>? {
        val prefs = activity.getSharedPreferences("app_updates", 0)
        val now = System.currentTimeMillis()
        if (!manual && (now - prefs.getLong("last", 0)) in 0L until 6 * 3600000L) return null
        if (activity.applicationInfo.flags and ApplicationInfo.FLAG_DEBUGGABLE != 0) return null
        val installed = pm.getPackageInfo(activity.packageName, 0).code()
        val body = java.io.ByteArrayOutputStream()
        fetch("https://api.github.com/repos/$REPO/releases?per_page=30", body, 2_000_000L)
        val release = latestApk(JSONArray(body.toString("UTF-8")), installed)
        prefs.edit().putLong("last", now).apply()
        folder.listFiles()?.filter { it.name != release?.let { r -> fileFor(r).name } }?.forEach { it.delete() }
        offer = release
        if (release == null) return null
        val ready = verified(fileFor(release), release)
        val unmetered = isUnmetered()
        return mapOf("version" to release.version, "code" to release.code,
            "size" to release.size, "ready" to ready, "unmetered" to unmetered)
    }

    private fun fileFor(release: ReleaseApk) = File(folder, "${release.code}.apk")

    private fun verified(file: File, release: ReleaseApk): Boolean {
        if (!file.isFile || file.length() != release.size) return false
        val hash = MessageDigest.getInstance("SHA-256")
        file.inputStream().buffered().use { input ->
            val buffer = ByteArray(65536)
            while (true) {
                val count = input.read(buffer)
                if (count == -1) break
                hash.update(buffer, 0, count)
            }
        }
        if (hash.digest().joinToString("") { "%02x".format(it) } != release.hash) return false
        val archive = pm.getPackageArchiveInfo(file.absolutePath, flags) ?: throw SecurityException()
        if (!validUpdate(pm.getPackageInfo(activity.packageName, flags), archive, release)) throw SecurityException()
        return true
    }

    private fun isUnmetered() =
        activity.getSystemService(ConnectivityManager::class.java)?.isActiveNetworkMetered == false

    private fun prepare(release: ReleaseApk, explicit: Boolean) {
        val target = fileFor(release)
        if (verified(target, release)) return
        folder.mkdirs()
        val partial = File.createTempFile("download", ".apk", folder)
        try {
            partial.outputStream().buffered().use { output ->
                var previous = 0
                fetch(release.url, output, release.size, !explicit) { bytes ->
                    val percent = (100L * bytes / release.size).toInt()
                    if (percent > previous) {
                        previous = percent
                        activity.runOnUiThread {
                            if (!activity.isFinishing && !activity.isDestroyed) {
                                channel.invokeMethod("progress", percent)
                            }
                        }
                    }
                }
            }
            if (!verified(partial, release)) throw SecurityException()
            check(partial.renameTo(target))
        } finally {
            partial.delete()
        }
    }

    private fun fetch(url: String, out: OutputStream, limit: Long, unmeteredOnly: Boolean = false, progress: ((Long) -> Unit)? = null) {
        var next = URL(url)
        repeat(3) {
            if (unmeteredOnly && !isUnmetered()) throw IOException()
            val connection = next.openConnection() as HttpsURLConnection
            try {
                connection.instanceFollowRedirects = false
                connection.connectTimeout = 10000
                connection.readTimeout = 20000
                connection.setRequestProperty("User-Agent", "SvoiDo-Android")
                when (connection.responseCode) {
                    301, 302, 303, 307, 308 -> {
                        next = URL(next, connection.getHeaderField("Location") ?: throw IOException())
                        require(next.protocol == "https" && next.port in listOf(-1, 443) &&
                            next.userInfo == null && next.host in setOf("release-assets.githubusercontent.com",
                                "objects.githubusercontent.com", "github.com"))
                    }
                    200 -> {
                        connection.inputStream.use { input ->
                            val buffer = ByteArray(65536)
                            var total = 0L
                            var networkCheck = 1_048_576L
                            while (true) {
                                val count = input.read(buffer)
                                if (count < 0) break
                                total += count
                                if (total > limit) throw IOException()
                                if (unmeteredOnly && total >= networkCheck) {
                                    if (!isUnmetered()) throw IOException()
                                    networkCheck = total + 1_048_576L
                                }
                                out.write(buffer, 0, count)
                                progress?.invoke(total)
                            }
                        }
                        return
                    }
                    else -> throw IOException()
                }
            } finally {
                connection.disconnect()
            }
        }
        throw IOException()
    }

    private fun openInstaller(file: File, result: MethodChannel.Result) {
        try {
            check(!activity.isFinishing && !activity.isDestroyed)
            if (Build.VERSION.SDK_INT >= 26 && !pm.canRequestPackageInstalls()) {
                activity.startActivity(Intent(Settings.ACTION_MANAGE_UNKNOWN_APP_SOURCES,
                    Uri.parse("package:${activity.packageName}")))
                result.success(false)
                return
            }
            val uri = FileProvider.getUriForFile(activity, "${activity.packageName}.viewer", file)
            activity.startActivity(Intent(Intent.ACTION_VIEW)
                .setDataAndType(uri, "application/vnd.android.package-archive")
                .addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION))
            result.success(true)
        } catch (_: Exception) {
            result.error("installer", "Installer unavailable", null)
        }
    }
}
