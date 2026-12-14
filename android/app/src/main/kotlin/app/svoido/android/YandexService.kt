package app.svoido.android

import java.io.IOException
import java.net.URL
import javax.net.ssl.HttpsURLConnection
import org.json.JSONObject

class AccountError @JvmOverloads constructor(val code: String, val status: Int? = null) : RuntimeException()

// Only the status crosses the platform channel, never URLs, response bodies or headers.
fun diskError(status: Int, api: Boolean = true): AccountError {
    val code = when (status) {
        401 -> if (api) "expired" else "network"
        403 -> "denied"
        404 -> "diskMissing"
        409, 412 -> "conflict"
        423 -> "diskLocked"
        429 -> "rate"
        507 -> "full"
        in 400..499 -> "diskRequest"
        else -> "unavailable"
    }
    return AccountError(code, status)
}

object YandexApi {
    const val PROFILE = "https://login.yandex.ru/info?format=json"
    const val DISK = "https://cloud-api.yandex.net/v1/disk/resources?path=app%3A%2F&fields=type"

    fun portrait(id: String): ByteArray {
        require(id.matches(Regex("[A-Za-z0-9_-]+/[A-Za-z0-9_-]+")))
        val http = URL("https://avatars.yandex.net/get-yapic/$id/islands-200").openConnection() as HttpsURLConnection
        try {
            http.connectTimeout = 3000
            http.readTimeout = 3000
            http.instanceFollowRedirects = false
            http.useCaches = false
            if (http.responseCode != 200) throw AccountError("unavailable")
            return http.inputStream.use { input ->
                val out = java.io.ByteArrayOutputStream()
                val buffer = ByteArray(8192)
                val deadline = android.os.SystemClock.elapsedRealtime() + 5000
                while (true) {
                    val count = input.read(buffer)
                    if (count < 0) break
                    if (out.size() + count > 262144 || android.os.SystemClock.elapsedRealtime() > deadline)
                        throw AccountError("invalid")
                    out.write(buffer, 0, count)
                }
                out.toByteArray()
            }
        } finally {
            http.disconnect()
        }
    }

    fun get(endpoint: String, token: String): JSONObject {
        require(endpoint == PROFILE || endpoint == DISK)
        val http = URL(endpoint).openConnection() as HttpsURLConnection
        try {
            http.connectTimeout = 10000
            http.readTimeout = 12000
            http.instanceFollowRedirects = false
            http.useCaches = false
            http.setRequestProperty("Authorization", "OAuth $token")
            return when (val status = http.responseCode) {
                200 -> JSONObject(http.inputStream.bufferedReader().use { it.readText() })
                else -> {
                    if (endpoint == DISK) throw diskError(status)
                    throw AccountError(when (status) {
                        401 -> "expired"
                        403 -> "denied"
                        else -> "unavailable"
                    })
                }
            }
        } catch (_: IOException) {
            throw AccountError("network")
        } finally {
            http.disconnect()
        }
    }
}

class YandexService(
    private val vault: AccountVault,
    private val client: String,
    private val get: (String, String) -> JSONObject = YandexApi::get,
    private val now: () -> Long = System::currentTimeMillis,
) {
    private fun summary(record: JSONObject?) = when {
        record == null -> mapOf("state" to "local")
        record.getString("client") != client || record.getLong("until") <= now() ->
            mapOf("state" to "expired")
        else -> mapOf("state" to "connected", "name" to record.getString("name"),
            "account" to DiskPackets.digest(record.getString("id"))).let { details ->
                if (record.has("avatar")) details + ("avatar" to record.getString("avatar")) else details
            }
    }

    fun status() = summary(vault.read())

    fun connect(token: String, seconds: Long): Map<String, String> {
        val start = now()
        if (seconds <= 0 || token.isBlank()) {
            throw AccountError("expired")
        }
        val until = if (seconds > (Long.MAX_VALUE - start) / 1000) Long.MAX_VALUE else start + seconds * 1000
        val profile = get(YandexApi.PROFILE, token)
        val id = profile.getString("id")
        require(id.isNotBlank() && id != "null")
        val record = JSONObject().put("client", client).put("id", id)
            .put("token", token).put("until", until)
        return saveProfile(record, profile)
    }

    fun refresh(owner: String?): Map<String, String> {
        val record = owned(owner)
        return try {
            val profile = get(YandexApi.PROFILE, record.getString("token"))
            if (profile.optString("id") != record.getString("id")) throw AccountError("wrongAccount")
            saveProfile(record, profile)
        } catch (e: AccountError) {
            if (e.code != "expired") throw e
            disconnect()
            mapOf("state" to "expired")
        }
    }

    private fun owned(owner: String?): JSONObject {
        val record = vault.read() ?: throw AccountError("expired")
        val current = summary(record)
        if (current["state"] != "connected") throw AccountError("expired")
        if (owner == null || current["account"] != owner) throw AccountError("wrongAccount")
        return record
    }

    fun photo(owner: String?, id: String?, load: (String) -> ByteArray): Map<String, String> {
        val record = owned(owner)
        if (id == null || id != record.optString("avatar")) throw AccountError("wrongAccount")
        if (!record.has("photo")) {
            val bytes = load(id)
            val bounds = android.graphics.BitmapFactory.Options().apply { inJustDecodeBounds = true }
            android.graphics.BitmapFactory.decodeByteArray(bytes, 0, bytes.size, bounds)
            if (bounds.outWidth !in 1..512 || bounds.outHeight !in 1..512) throw AccountError("invalid")
            record.put("photo", android.util.Base64.encodeToString(bytes, android.util.Base64.NO_WRAP))
            vault.write(record)
        }
        return mapOf("photo" to record.getString("photo"))
    }

    private fun saveProfile(record: JSONObject, profile: JSONObject): Map<String, String> {
        val name = listOf("display_name", "real_name", "first_name", "login")
            .firstOrNull { !profile.isNull(it) && profile.optString(it).isNotBlank() }
            ?.let { profile.getString(it).trim().replace(Regex("[\\p{Cc}\\p{Cf}&&[^\u200D]]"), " ") }
            ?: record.optString("name", "Yandex ID")
        record.put("name", name.substring(0, name.offsetByCodePoints(0, minOf(160, name.codePointCount(0, name.length)))))
        val avatar = profile.optString("default_avatar_id")
        if (!profile.optBoolean("is_avatar_empty") && avatar.length in 3..256 &&
            avatar.matches(Regex("[A-Za-z0-9_-]+/[A-Za-z0-9_-]+"))) {
            if (record.optString("avatar") != avatar) record.remove("photo")
            record.put("avatar", avatar)
        } else if (profile.optBoolean("is_avatar_empty")) {
            record.remove("avatar")
            record.remove("photo")
        }
        vault.write(record)
        return summary(record)
    }

    fun checkDisk(): Map<String, String> {
        val record = vault.read() ?: throw AccountError("expired")
        if (summary(record)["state"] != "connected") throw AccountError("expired")
        try {
            val folder = get(YandexApi.DISK, record.getString("token"))
            if (folder.optString("type") != "dir") throw AccountError("diskResponse")
            return summary(record) + ("disk" to "ok")
        } catch (e: AccountError) {
            if (e.code != "expired") throw e
            vault.clear()
            return mapOf("state" to "expired")
        }
    }

    var network: android.net.Network? = null

    fun packet(action: String, account: String?, file: String?, body: String?): Map<String, String> {
        val record = owned(account)
        try {
            return mapOf("value" to DiskPackets(record.getString("token"), network).execute(action, file, body))
        } catch (e: AccountError) {
            if (e.code == "expired") vault.clear()
            throw e
        }
    }

    fun disconnect(): Map<String, String> {
        vault.clear()
        return summary(null)
    }
}
