package app.svoido.android;

import android.graphics.Bitmap;
import android.graphics.BitmapFactory;
import java.io.ByteArrayInputStream;
import java.io.ByteArrayOutputStream;
import org.junit.Test;
import static org.junit.Assert.*;

public class WallpaperTest {
    @Test
    public void normalisesSupportedFormatsAndBoundsResolution() {
        Bitmap source = Bitmap.createBitmap(3200, 800, Bitmap.Config.ARGB_8888);
        try {
            for (Bitmap.CompressFormat format : new Bitmap.CompressFormat[] {
                    Bitmap.CompressFormat.JPEG, Bitmap.CompressFormat.PNG, Bitmap.CompressFormat.WEBP }) {
                ByteArrayOutputStream raw = new ByteArrayOutputStream();
                assertTrue(source.compress(format, 90, raw));
                byte[] result = WallpaperPicker.optimise(new ByteArrayInputStream(raw.toByteArray()));
                BitmapFactory.Options bounds = new BitmapFactory.Options();
                bounds.inJustDecodeBounds = true;
                BitmapFactory.decodeByteArray(result, 0, result.length, bounds);
                assertEquals("image/jpeg", bounds.outMimeType);
                assertEquals(1600, bounds.outWidth);
                assertEquals(400, bounds.outHeight);
            }
        } finally {
            source.recycle();
        }
    }

    @Test(expected = IllegalArgumentException.class)
    public void rejectsInvalidImage() {
        WallpaperPicker.optimise(new ByteArrayInputStream(new byte[] {0, 1, 2}));
    }
}
