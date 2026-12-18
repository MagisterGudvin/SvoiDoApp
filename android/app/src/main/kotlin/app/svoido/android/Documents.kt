package app.svoido.android

import android.app.Activity
import android.content.Intent
import android.net.Uri
import android.provider.OpenableColumns
import androidx.core.content.FileProvider
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.io.ByteArrayOutputStream
import java.io.File
import java.io.InputStream
import java.util.UUID
import java.util.concurrent.Executors

class Documents(private val activity: Activity) : MethodChannel.MethodCallHandler {
    companion object {
        const val REQUEST = 4813
        private val executor = Executors.newSingleThreadExecutor()

        @JvmStatic fun readLimited(stream: InputStream, limit: Int): ByteArray {
            val out = ByteArrayOutputStream()
            val block = ByteArray(16384)
            while (true) {
                val n = stream.read(block)
                if (n < 0) break
                require(n <= limit - out.size())
                out.write(block, 0, n)
            }
            return out.toByteArray()
        }
    }

    private var pending: MethodChannel.Result? = null
    private var writing: ByteArray? = null
    private var limit = 0
    private var backup = false

    private fun clearOldViews(): Boolean {
        val root = File(activity.cacheDir, "viewer")
        if (!root.exists()) return true
        val entries = root.listFiles() ?: return false
        val cutoff = System.currentTimeMillis() - 86400000L
        var success = true
        for (dir in entries) {
            if (dir.isDirectory && dir.lastModified() in 1L until cutoff &&
                dir.canonicalFile == dir.absoluteFile &&
                runCatching { UUID.fromString(dir.name).toString() }.getOrNull() == dir.name &&
                !dir.deleteRecursively()) success = false
        }
        return success
    }

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        if (pending != null) return result.error("busy", null, null)
        try {
            if (call.method == "clearOldViews" || call.method == "backupDate") {
                executor.execute {
                    val value = runCatching {
                        if (call.method == "clearOldViews") clearOldViews()
                        else activity.getSharedPreferences("exports", 0).getLong("backup", 0L)
                    }.getOrNull()
                    activity.runOnUiThread { result.success(value) }
                }
                return
            }
            val name = call.argument<String>("name") ?: "SvoiDo"
            val mime = call.argument<String>("mime") ?: "*/*"
            val bytes = call.argument<ByteArray>("bytes")
            if (call.method == "encrypt" || call.method == "decrypt") {
                if (android.os.Build.VERSION.SDK_INT < 26) return result.error("unsupported", null, null)
                val password = requireNotNull(call.argument<String>("password")).toCharArray()
                val encrypt = call.method == "encrypt"
                executor.execute {
                    try {
                        val output = ProtectedBackup.transform(requireNotNull(bytes), password, encrypt)
                        activity.runOnUiThread { result.success(output) }
                    } catch (_: Exception) {
                        activity.runOnUiThread { result.error(if (encrypt) "file" else "unlock", null, null) }
                    } finally {
                        password.fill('\u0000')
                    }
                }
                return
            }
            if (call.method == "view") {
                view(name, mime, requireNotNull(bytes), result)
                return
            }
            val action = when (call.method) {
                "save" -> Intent.ACTION_CREATE_DOCUMENT
                "pick", "photo", "import" -> Intent.ACTION_OPEN_DOCUMENT
                else -> return result.notImplemented()
            }
            val intent = Intent(action).addCategory(Intent.CATEGORY_OPENABLE)
            intent.type = if (call.method == "photo") "image/*" else mime
            if (action == Intent.ACTION_CREATE_DOCUMENT) {
                backup = call.argument<Boolean>("backup") == true
                writing = requireNotNull(bytes)
                intent.putExtra(Intent.EXTRA_TITLE, name)
            }
            limit = if (call.method == "import") 16777216 else 5242880
            pending = result
            activity.startActivityForResult(intent, REQUEST)
        } catch (_: Exception) {
            pending = null
            writing = null
            result.error("file", null, null)
        }
    }

    fun finish(code: Int, data: Intent?) {
        val result = pending ?: return
        val isBackup = backup
        backup = false
        val bytes = writing
        val max = limit
        pending = null
        writing = null
        val uri = data?.data
        if (code != Activity.RESULT_OK || uri == null) return result.success(null)
        if (uri.scheme != "content" || uri.authority == activity.packageName + ".viewer")
            return result.error("file", null, null)
        executor.execute {
            try {
                val resolver = activity.contentResolver
                if (bytes != null) {
                    checkNotNull(resolver.openOutputStream(uri, "wt")).use { it.write(bytes) }
                    if (isBackup) runCatching {
                        activity.getSharedPreferences("exports", 0).edit()
                            .putLong("backup", System.currentTimeMillis()).apply()
                    }
                    activity.runOnUiThread { result.success(true) }
                } else {
                    val name = resolver.query(uri, arrayOf(OpenableColumns.DISPLAY_NAME), null, null, null)
                        ?.use { if (it.moveToFirst()) it.getString(0) else null } ?: "file"
                    val mime = resolver.getType(uri) ?: "application/octet-stream"
                    val content = checkNotNull(resolver.openInputStream(uri)).use { readLimited(it, max) }
                    activity.runOnUiThread { result.success(mapOf("name" to name, "mime" to mime, "bytes" to content)) }
                }
            } catch (e: Exception) {
                activity.runOnUiThread { result.error(if (e is IllegalArgumentException) "limit" else "file", null, null) }
            }
        }
    }

    private fun view(name: String, mime: String, bytes: ByteArray, result: MethodChannel.Result) {
        executor.execute {
            try {
                val root = File(activity.cacheDir, "viewer")
                clearOldViews()
                val dir = File(root, UUID.randomUUID().toString())
                check(dir.mkdirs())
                require(name.isNotEmpty() && name != "." && name != ".." && '/' !in name && '\\' !in name)
                val file = File(dir, name)
                file.writeBytes(bytes)
                val uri: Uri = FileProvider.getUriForFile(activity, activity.packageName + ".viewer", file)
                activity.runOnUiThread {
                    try {
                        activity.startActivity(Intent(Intent.ACTION_VIEW).setDataAndType(uri, mime)
                            .addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION))
                        result.success(true)
                    } catch (_: Exception) { result.error("viewer", null, null) }
                }
            } catch (_: Exception) { activity.runOnUiThread { result.error("file", null, null) } }
        }
    }
}
