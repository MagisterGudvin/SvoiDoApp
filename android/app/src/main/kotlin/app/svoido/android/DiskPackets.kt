package app.svoido.android

import java.io.ByteArrayOutputStream
import java.io.IOException
import java.net.URL
import java.security.MessageDigest
import javax.net.ssl.HttpsURLConnection
import org.json.JSONArray
import org.json.JSONObject

class DiskPackets(private val token: String, private val network: android.net.Network? = null) {
    companion object {
        private const val API = "https://cloud-api.yandex.net/v1/disk/resources"
        private const val ROOT = "app%3A%2F"
        private const val MAX = 2097152
        private val filename = Regex("""sv1-[a-f0-9-]{36}-[1-9][0-9]*-[1-9][0-9]*-[a-f0-9]{64}\.json""")
        @JvmStatic fun digest(text: String): String =
            MessageDigest.getInstance("SHA-256").digest(text.toByteArray())
                .joinToString("") { "%02x".format(it) }

        @JvmStatic fun transferAllowed(url: URL): Boolean =
            url.protocol == "https" && url.userInfo == null && url.port in listOf(-1,443) &&
                listOf(".yandex.net", ".yandex.ru", ".yandex.com", ".yandexcloud.net")
                    .any { url.host.endsWith(it) }
    }

    private fun request(address: String, api: Boolean, body: String? = null): String {
        val url = URL(address)
        if (api) require(address.startsWith(API)) else require(transferAllowed(url))
        val http = (network?.openConnection(url) ?: url.openConnection()) as HttpsURLConnection
        try {
            http.connectTimeout = 10000
            http.readTimeout = 20000
            http.instanceFollowRedirects = false
            http.useCaches = false
            if (api) http.setRequestProperty("Authorization", "OAuth $token")
            if (body != null) {
                val bytes = body.toByteArray()
                require(!api && bytes.size <= MAX)
                http.requestMethod = "PUT"
                http.doOutput = true
                http.setFixedLengthStreamingMode(bytes.size)
                http.setRequestProperty("Content-Type", "application/json")
                http.outputStream.use { it.write(bytes) }
            }
            when (http.responseCode) {
                200, 201 -> if (body != null) return ""
                401 -> throw AccountError(if (api) "expired" else "network")
                403 -> throw AccountError("denied")
                409, 412 -> throw AccountError("conflict")
                429 -> throw AccountError("rate")
                507 -> throw AccountError("full")
                else -> throw AccountError("unavailable")
            }
            val out = ByteArrayOutputStream()
            http.inputStream.use { stream ->
                val buf = ByteArray(16384)
                while (true) {
                    val n = stream.read(buf)
                    if (n < 0) break
                    if (out.size() + n > MAX) throw AccountError("invalid")
                    out.write(buf, 0, n)
                }
            }
            return out.toString("UTF-8")
        } catch (_: IOException) {
            throw AccountError("network")
        } finally {
            http.disconnect()
        }
    }

    private fun list(): String {
        val names = JSONArray()
        var offset = 0
        do {
            val page = JSONObject(request(
                "$API?path=$ROOT&limit=100&offset=$offset&sort=name&fields=_embedded.items.name,_embedded.total", true
            )).getJSONObject("_embedded")
            val items = page.getJSONArray("items")
            for (i in 0 until items.length()) {
                val name = items.getJSONObject(i).getString("name")
                if (name.startsWith("sv1-")) names.put(name)
            }
            offset += items.length()
            if (offset >= page.getInt("total")) return names.toString()
            if (items.length() == 0) throw AccountError("network")
        } while (offset < 50000)
        throw AccountError("invalid")
    }

    private fun link(path: String): String =
        JSONObject(request("$API/$path", true)).getString("href")

    fun execute(action: String, file: String?, body: String?): String {
        if (action == "listPackets") return list()
        require(file != null && filename.matches(file))
        val path = "path=$ROOT$file"
        fun read() = request(link("download?$path"), false)
        if (action == "readPacket") return read()
        require(action == "putPacket" && body != null && file.endsWith("-${digest(body)}.json"))
        try {
            request(link("upload?$path&overwrite=false"), false, body)
        } catch (error: AccountError) {
            if (error.code != "conflict") throw error
            if (read() != body) throw AccountError("invalid")
        }
        return "ok"
    }
}
