package app.svoido.android

import android.app.Activity
import android.content.Context
import android.content.Intent
import android.net.Uri
import android.provider.DocumentsContract
import android.provider.OpenableColumns
import androidx.work.Constraints
import androidx.work.Data
import androidx.work.ExistingPeriodicWorkPolicy
import androidx.work.PeriodicWorkRequest
import androidx.work.WorkManager
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import org.json.JSONArray
import org.json.JSONObject
import java.security.MessageDigest
import java.text.SimpleDateFormat
import java.util.Date
import java.util.Locale
import java.util.UUID
import java.util.concurrent.Executors
import java.util.concurrent.TimeUnit

/** Opt-in local SAF folder. Never enumerate or prune documents by name alone. */
class LocalBackups(private val activity: Activity) : MethodChannel.MethodCallHandler {
    private var pending: MethodChannel.Result? = null
    private var keep = 7

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        if (pending != null) return result.error("busy", null, null)
        when (call.method) {
            "status" -> result.success(status(activity))
            "disable" -> respond(result) {
                val p = prefs(activity)
                val tree = p.getString("tree", null)
                check(p.edit().remove("tree").remove("session").remove("failed").commit())
                WorkManager.getInstance(activity).cancelUniqueWork(NAME).result.get()
                if (tree != null) release(activity, Uri.parse(tree))
            }
            "choose" -> {
                val limit = call.arguments as? Int
                if (limit !in listOf(3, 7, 14, 30)) return result.error("limit", null, null)
                keep = requireNotNull(limit)
                pending = result
                try {
                    activity.startActivityForResult(Intent(Intent.ACTION_OPEN_DOCUMENT_TREE)
                        .putExtra(Intent.EXTRA_LOCAL_ONLY, true)
                        .addFlags(ACCESS or Intent.FLAG_GRANT_PERSISTABLE_URI_PERMISSION or
                            Intent.FLAG_GRANT_PREFIX_URI_PERMISSION), REQUEST)
                } catch (_: Exception) {
                    pending = null
                    result.error("folder", null, null)
                }
            }
            else -> result.notImplemented()
        }
    }

    private fun respond(result: MethodChannel.Result, block: () -> Unit) {
        executor.execute {
            try {
                block()
                activity.runOnUiThread { result.success(status(activity)) }
            } catch (_: Exception) {
                activity.runOnUiThread { result.error("folder", null, null) }
            }
        }
    }

    fun finish(code: Int, data: Intent?) {
        val result = pending ?: return
        pending = null
        val uri = data?.data
        if (code != Activity.RESULT_OK || uri == null) return result.success(status(activity))
        val limit = keep
        respond(result) {
            require(uri.scheme == "content" && uri.authority == "com.android.externalstorage.documents" &&
                DocumentsContract.isTreeUri(uri))
            val p = prefs(activity)
            val old = p.getString("tree", null)
            activity.contentResolver.takePersistableUriPermission(uri, ACCESS)
            val session = UUID.randomUUID().toString()
            val work = PeriodicWorkRequest.Builder(SyncWorker::class.java, 24, TimeUnit.HOURS)
                .setInputData(Data.Builder().putString("backup", session).build())
                .setConstraints(Constraints.Builder().setRequiresStorageNotLow(true).build())
                .setInitialDelay(10, TimeUnit.SECONDS).build()
            try {
                WorkManager.getInstance(activity).enqueueUniquePeriodicWork(NAME,
                    ExistingPeriodicWorkPolicy.CANCEL_AND_REENQUEUE, work).result.get()
                val update = p.edit().putString("session", session).putString("tree", uri.toString())
                    .putInt("keep", limit).remove("failed")
                if (old != uri.toString()) update.remove("last")
                check(update.commit())
            } catch (e: Exception) {
                if (old != uri.toString()) release(activity, uri)
                throw e
            }
            if (old != null && old != uri.toString()) release(activity, Uri.parse(old))
        }
    }

    companion object {
        const val REQUEST = 4871
        private const val NAME = "svoido.local.backups"
        private const val ACCESS = Intent.FLAG_GRANT_READ_URI_PERMISSION or Intent.FLAG_GRANT_WRITE_URI_PERMISSION
        private const val LIMIT = 16 * 1024 * 1024
        private val executor = Executors.newSingleThreadExecutor()
        private fun prefs(c: Context) = c.getSharedPreferences(NAME, Context.MODE_PRIVATE)
        private fun release(c: Context, uri: Uri) {
            try { c.contentResolver.releasePersistableUriPermission(uri, ACCESS) } catch (_: SecurityException) { }
        }
        private fun status(c: Context): Map<String, Any> {
            val p = prefs(c)
            val tree = p.getString("tree", null)
            return mapOf("enabled" to (tree != null), "keep" to p.getInt("keep", 7),
                "failed" to p.getBoolean("failed", false), "last" to p.getLong("last", 0L),
                "folder" to if (tree == null) "" else DocumentsContract.getTreeDocumentId(Uri.parse(tree)))
        }
        fun enabled(c: Context, session: String) = session == prefs(c).getString("session", null)
        fun failure(c: Context, session: String) {
            if (enabled(c, session)) prefs(c).edit().putBoolean("failed", true).apply()
        }
        fun save(c: Context, session: String, data: ByteArray, result: MethodChannel.Result) {
            executor.execute {
                try {
                    require(enabled(c, session) && data.size in 1..LIMIT)
                    val p = prefs(c)
                    val tree = Uri.parse(requireNotNull(p.getString("tree", null)))
                    val parent = DocumentsContract.buildDocumentUriUsingTree(tree, DocumentsContract.getTreeDocumentId(tree))
                    val resolver = c.contentResolver
                    val stamp = SimpleDateFormat("yyyyMMdd-HHmmss", Locale.US).format(Date())
                    val name = "SvoiDo-$stamp-${UUID.randomUUID()}.json"
                    val uri = checkNotNull(DocumentsContract.createDocument(resolver, parent, "application/json", name))
                    checkNotNull(resolver.openOutputStream(uri, "wt")).use { it.write(data) }
                    val checksum = hash(data)
                    check(matches(c, uri, name, checksum))
                    val key = "files.$tree"
                    val files = JSONArray(p.getString(key, "[]") ?: "[]")
                    files.put(JSONObject().put("uri", uri.toString()).put("name", name).put("hash", checksum))
                    val now = System.currentTimeMillis()
                    check(p.edit().putString(key, files.toString()).putLong("last", now)
                        .putBoolean("failed", false).commit())
                    c.getSharedPreferences("exports", 0).edit().putLong("backup", now).apply()
                    val limit = p.getInt("keep", 7).coerceIn(3, 30)
                    while (files.length() > limit && enabled(c, session)) {
                        val record = files.getJSONObject(0)
                        val old = Uri.parse(record.getString("uri"))
                        if (eligible(tree, uri, old, record.getString("name")) &&
                            matches(c, old, record.getString("name"), record.getString("hash"))) {
                            check(DocumentsContract.deleteDocument(resolver, old))
                        }
                        files.remove(0)
                        check(p.edit().putString(key, files.toString()).commit())
                    }
                    result.success(true)
                } catch (_: Exception) {
                    failure(c, session)
                    result.error("backup", null, null)
                }
            }
        }
        @JvmStatic fun eligible(tree: Uri, fresh: Uri, old: Uri, name: String): Boolean {
            if (old == fresh || old.authority != tree.authority || old.scheme != "content" ||
                !DocumentsContract.isTreeUri(old) || !name.matches(Regex("SvoiDo-[0-9]{8}-[0-9]{6}-[a-f0-9-]{36}[.]json"))) return false
            val folder = DocumentsContract.getTreeDocumentId(tree)
            return DocumentsContract.getTreeDocumentId(old) == folder &&
                DocumentsContract.getDocumentId(old) == folder.trimEnd('/') + "/" + name
        }
        private fun hash(data: ByteArray) = android.util.Base64.encodeToString(
            MessageDigest.getInstance("SHA-256").digest(data), android.util.Base64.NO_WRAP)
        private fun matches(c: Context, uri: Uri, name: String, expected: String): Boolean {
            val resolver = c.contentResolver
            val actual = resolver.query(uri, arrayOf(OpenableColumns.DISPLAY_NAME), null, null, null)
                ?.use { if (it.moveToFirst()) it.getString(0) else null }
            if (actual != name) return false
            return checkNotNull(resolver.openInputStream(uri)).use {
                hash(Documents.readLimited(it, LIMIT)) == expected
            }
        }
    }
}
