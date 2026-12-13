package app.svoido.android

import java.io.IOException
import java.net.URL
import javax.net.ssl.HttpsURLConnection
import org.json.JSONObject

class AccountError(val code: String) : RuntimeException()

object YandexApi {
    const val PROFILE = "https://login.yandex.ru/info?format=json"
    const val DISK = "https://cloud-api.yandex.net/v1/disk/resources?path=app%3A%2F&fields=type"

    fun get(endpoint: String, token: String): JSONObject {
        require(endpoint == PROFILE || endpoint == DISK)
        val http = URL(endpoint).openConnection() as HttpsURLConnection
        try {
            http.connectTimeout = 10000
            http.readTimeout = 12000
            http.instanceFollowRedirects = false
            http.useCaches = false
            http.setRequestProperty("Authorization", "OAuth $token")
            return when (http.responseCode) {
                200 -> JSONObject(http.inputStream.bufferedReader().use { it.readText() })
                401 -> throw AccountError("expired")
                403 -> throw AccountError("denied")
                else -> throw AccountError("unavailable")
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
        val name = listOf("display_name", "real_name", "first_name", "login")
            .firstOrNull { !profile.isNull(it) && profile.optString(it).isNotBlank() }
            ?.let { profile.getString(it).trim().take(160) } ?: "Yandex ID"
        val record = JSONObject().put("client", client).put("id", id).put("name", name)
            .put("token", token).put("until", until)
        val avatar = profile.optString("default_avatar_id")
        if (!profile.optBoolean("is_avatar_empty") && avatar.length in 3..256 &&
            avatar.matches(Regex("[A-Za-z0-9_-]+/[A-Za-z0-9_-]+"))) {
            record.put("avatar", avatar)
        }
        vault.write(record)
        return summary(record)
    }

    fun checkDisk(): Map<String, String> {
        val record = vault.read() ?: throw AccountError("expired")
        if (summary(record)["state"] != "connected") throw AccountError("expired")
        try {
            val folder = get(YandexApi.DISK, record.getString("token"))
            if (folder.optString("type") != "dir") throw AccountError("unavailable")
            return summary(record) + ("disk" to "ok")
        } catch (e: AccountError) {
            if (e.code != "expired") throw e
            vault.clear()
            return mapOf("state" to "expired")
        }
    }

    var network: android.net.Network? = null

    fun packet(action: String, account: String?, file: String?, body: String?): Map<String, String> {
        val record = vault.read() ?: throw AccountError("expired")
        val status = summary(record)
        if (status["state"] != "connected") throw AccountError("expired")
        if (account == null || account != status["account"]) throw AccountError("wrongAccount")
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
