package app.svoido.android

import android.content.Intent

/** External intents may request navigation or an editable preview, never a write. */
object TaskEntry {
    private const val PREFIX = "app.svoido.android.shortcut."
    private val destinations = mapOf(
        PREFIX + "new" to "new",
        PREFIX + "day" to "day",
        PREFIX + "search" to "search"
    )

    fun accepts(intent: Intent) = intent.action == Intent.ACTION_SEND || intent.action.orEmpty() in destinations.keys

    @JvmStatic
    fun consume(intent: Intent): Map<String, String>? {
        if (!accepts(intent)) return null
        val destination = destinations[intent.action.orEmpty()]
        intent.action = null
        if (intent.flags and Intent.FLAG_ACTIVITY_LAUNCHED_FROM_HISTORY != 0) return null
        if (destination != null) return mapOf("kind" to destination)
        val invalid = mapOf("kind" to "invalid")
        return try {
            if (intent.type != "text/plain" || intent.hasExtra(Intent.EXTRA_STREAM)) return invalid
            intent.clipData?.let { clip ->
                if (clip.itemCount != 1 || clip.getItemAt(0).uri != null || clip.getItemAt(0).intent != null) return invalid
            }
            val body = intent.getCharSequenceExtra(Intent.EXTRA_TEXT) ?: return invalid
            if (body.length > 32000 || body.isBlank() || '\u0000' in body) return invalid
            val subject = intent.getCharSequenceExtra(Intent.EXTRA_SUBJECT)
                ?.takeIf { it.length <= 500 && '\u0000' !in it }?.toString().orEmpty()
            mapOf("kind" to "share", "body" to body.toString(), "subject" to subject)
        } catch (_: RuntimeException) {
            invalid
        } finally {
            intent.replaceExtras(null as android.os.Bundle?)
            intent.clipData = null
        }
    }
}
