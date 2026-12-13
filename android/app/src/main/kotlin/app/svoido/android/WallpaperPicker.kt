package app.svoido.android

import android.app.Activity
import android.content.Intent
import android.graphics.Bitmap
import android.graphics.BitmapFactory
import android.graphics.Matrix
import android.media.ExifInterface
import android.os.Build
import android.provider.MediaStore
import io.flutter.plugin.common.MethodChannel
import java.io.ByteArrayOutputStream
import java.io.InputStream
import kotlin.concurrent.thread

class WallpaperPicker(private val activity: Activity) {
    private var pending: MethodChannel.Result? = null

    @Suppress("DEPRECATION")
    fun choose(files: Boolean, result: MethodChannel.Result) {
        if (pending != null) return result.error("busy", null, null)
        val picker = if (!files && Build.VERSION.SDK_INT >= 33)
            Intent(MediaStore.ACTION_PICK_IMAGES).setType("image/*") else null
        val intent = if (picker?.resolveActivity(activity.packageManager) != null) picker
            else Intent(Intent.ACTION_OPEN_DOCUMENT).addCategory(Intent.CATEGORY_OPENABLE)
                .setType("image/*").putExtra(Intent.EXTRA_MIME_TYPES, formats)
        pending = result
        try {
            activity.startActivityForResult(intent, REQUEST)
        } catch (_: Exception) {
            pending = null
            result.error("unavailable", null, null)
        }
    }

    fun finish(code: Int, data: Intent?) {
        val result = pending ?: return
        val uri = data?.data
        if (code != Activity.RESULT_OK || uri == null) {
            pending = null
            return result.success(null)
        }
        thread(name = "wallpaper-import") {
            val bytes = try {
                require(uri.scheme == "content")
                activity.contentResolver.openInputStream(uri)?.use { optimise(it) }
            } catch (_: Exception) {
                null
            } catch (_: OutOfMemoryError) {
                null
            }
            activity.runOnUiThread {
                pending = null
                if (bytes == null) result.error("image", null, null) else result.success(bytes)
            }
        }
    }

    companion object {
        const val REQUEST = 4607
        private val formats = arrayOf("image/jpeg", "image/png", "image/webp")

        @JvmStatic
        fun optimise(input: InputStream): ByteArray {
            val raw = ByteArrayOutputStream()
            val block = ByteArray(32768)
            while (true) {
                val n = input.read(block)
                if (n < 0) break
                require(raw.size() + n <= 24 * 1024 * 1024)
                raw.write(block, 0, n)
            }
            val bytes = raw.toByteArray()
            val opts = BitmapFactory.Options().apply { inJustDecodeBounds = true }
            BitmapFactory.decodeByteArray(bytes, 0, bytes.size, opts)
            require(opts.outMimeType in formats && opts.outWidth in 1..16000 && opts.outHeight in 1..16000)
            require(opts.outWidth.toLong() * opts.outHeight <= 48000000L)
            opts.inJustDecodeBounds = false
            opts.inSampleSize = 1
            while (maxOf(opts.outWidth, opts.outHeight) / opts.inSampleSize > 2560) {
                opts.inSampleSize *= 2
            }
            val orientation = runCatching {
                ExifInterface(bytes.inputStream()).getAttributeInt(ExifInterface.TAG_ORIENTATION, 1)
            }.getOrDefault(1)
            val bitmap = requireNotNull(BitmapFactory.decodeByteArray(bytes, 0, bytes.size, opts))
            val matrix = Matrix().apply {
                when (orientation) {
                    2 -> setScale(-1f, 1f)
                    3 -> setRotate(180f)
                    4 -> setScale(1f, -1f)
                    5 -> { setRotate(90f); postScale(-1f, 1f) }
                    6 -> setRotate(90f)
                    7 -> { setRotate(-90f); postScale(-1f, 1f) }
                    8 -> setRotate(-90f)
                }
            }
            val rotated = Bitmap.createBitmap(bitmap, 0, 0, bitmap.width, bitmap.height, matrix, true)
            if (rotated !== bitmap) bitmap.recycle()
            return try {
                val output = ByteArrayOutputStream()
                check(rotated.compress(Bitmap.CompressFormat.JPEG, 88, output))
                output.toByteArray()
            } finally { rotated.recycle() }
        }
    }
}
