package app.svoido.android

import java.io.ByteArrayOutputStream
import java.io.IOException
import java.net.URL
import java.security.MessageDigest
import javax.net.ssl.HttpsURLConnection
import org.json.JSONArray
import org.json.JSONObject

class DiskPackets @JvmOverloads constructor(
    private val token: String,
    network: android.net.Network? = null,
    private val open: (URL) -> HttpsURLConnection = { url ->
        (network?.openConnection(url) ?: url.openConnection()) as HttpsURLConnection
    },
) {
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

    private fun request(
        address: String, api: Boolean, body: String? = null, redirected: Boolean = false,
    ): String {
        val url = URL(address)
        if (api) require(address.startsWith(API)) else require(transferAllowed(url))
        val http = open(url)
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
            when (val status = http.responseCode) {
                200, 201 -> if (body != null) return ""
                // Disk download links may return a single 302 to Yandex storage.
                // Never replay a PUT or forward the API authorization header.
                302 -> {
                    if (api || body != null || redirected) throw AccountError("diskResponse", status)
                    val location = http.getHeaderField("Location") ?: throw AccountError("diskResponse", status)
                    val target = try {
                        java.net.URI(location).parseServerAuthority()
                    } catch (_: java.net.URISyntaxException) {
                        throw AccountError("diskResponse", status)
                    }
                    if (target.scheme != "https" || target.userInfo != null || target.fragment != null ||
                        target.port !in listOf(-1, 443) || target.host?.endsWith(".storage.yandex.net") != true)
                        throw AccountError("diskResponse", status)
                    return request(location, api = false, redirected = true)
                }
                else -> throw diskError(status, api)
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

    // Some API responses reject the optional projection. Retry only the first
    // read, never a write, and keep pagination consistent for subsequent pages.
    fun listPages(fetch: (String) -> String): String {
        var projection = "&fields=_embedded.items.name,_embedded.total"
        val names = JSONArray()
        var offset = 0
        do {
            val base = "$API?path=$ROOT&limit=100&offset=$offset&sort=name"
            val data = try {
                fetch(base + projection)
            } catch (e: AccountError) {
                if (offset != 0 || (e.status != 400 && e.status != 406)) throw e
                projection = ""
                fetch(base)
            }
            val page = JSONObject(data).getJSONObject("_embedded")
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
        if (action == "listPackets") return try {
            listPages { request(it, true) }
        } catch (_: org.json.JSONException) {
            throw AccountError("diskResponse")
        }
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
