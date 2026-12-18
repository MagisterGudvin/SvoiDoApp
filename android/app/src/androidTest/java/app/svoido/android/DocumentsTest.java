package app.svoido.android;

import android.content.Context;
import android.net.Uri;
import androidx.core.content.FileProvider;
import androidx.test.platform.app.InstrumentationRegistry;
import java.io.ByteArrayInputStream;
import java.io.File;
import java.io.InputStream;
import java.nio.file.Files;
import org.junit.Test;
import static org.junit.Assert.*;

public class DocumentsTest {
    @Test
    public void protectedCopyAuthenticatesBeforeReturningPlaintext() throws Exception {
        byte[] source = "Список покупок".getBytes("UTF-8");
        char[] password = "Пароль для проверки".toCharArray();
        byte[] sealed = ProtectedBackup.transform(source, password, true);
        assertFalse(java.util.Arrays.equals(sealed, ProtectedBackup.transform(source, password, true)));
        assertArrayEquals(source, ProtectedBackup.transform(sealed, password, false));
        sealed[sealed.length - 1] ^= 1;
        try {
            ProtectedBackup.transform(sealed, password, false);
            fail("Tampering must fail");
        } catch (java.security.GeneralSecurityException expected) { }
    }

    @Test
    public void limitsInputAndRestrictsViewerToPrivateCache() throws Exception {
        byte[] bytes = new byte[16385];
        bytes[16384] = 77;
        assertArrayEquals(bytes, Documents.readLimited(new ByteArrayInputStream(bytes), bytes.length));
        try {
            Documents.readLimited(new ByteArrayInputStream(bytes), bytes.length - 1);
            fail("Expected size rejection");
        } catch (IllegalArgumentException expected) { }
        Context context = InstrumentationRegistry.getInstrumentation().getTargetContext();
        String authority = context.getPackageName() + ".viewer";
        File dir = new File(context.getCacheDir(), "viewer");
        assertTrue(dir.mkdirs() || dir.isDirectory());
        File file = File.createTempFile("example", ".pdf", dir);
        try {
            Files.write(file.toPath(), bytes);
            Uri uri = FileProvider.getUriForFile(context, authority, file);
            assertEquals("content", uri.getScheme());
            try (InputStream input = context.getContentResolver().openInputStream(uri)) {
                assertArrayEquals(bytes, Documents.readLimited(input, bytes.length));
            }
            try {
                FileProvider.getUriForFile(context, authority, new File(context.getFilesDir(), "private.db"));
                fail("Private application data must not be shared");
            } catch (IllegalArgumentException expected) { }
        } finally {
            file.delete();
        }
    }
}
