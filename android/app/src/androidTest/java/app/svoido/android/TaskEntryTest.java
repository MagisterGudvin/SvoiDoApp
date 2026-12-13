package app.svoido.android;

import android.content.Context;
import android.content.Intent;
import android.content.pm.ShortcutInfo;
import android.content.pm.ShortcutManager;
import android.net.Uri;
import androidx.test.platform.app.InstrumentationRegistry;
import java.util.Arrays;
import java.util.HashSet;
import java.util.Map;
import java.util.Set;
import org.junit.Test;
import static org.junit.Assert.*;

public class TaskEntryTest {
    @Test
    public void consumesPlainTextOnceAndRejectsFilesAndHistory() {
        Intent share = new Intent(Intent.ACTION_SEND).setType("text/plain")
            .putExtra(Intent.EXTRA_SUBJECT, "Прочитать")
            .putExtra(Intent.EXTRA_TEXT, "https://example.org");
        Map<String, String> entry = TaskEntry.consume(share);
        assertEquals("share", entry.get("kind"));
        assertEquals("Прочитать", entry.get("subject"));
        assertEquals("https://example.org", entry.get("body"));
        assertFalse(share.hasExtra(Intent.EXTRA_TEXT));
        assertNull(TaskEntry.consume(share));
        Intent file = new Intent(Intent.ACTION_SEND).setType("text/plain")
            .putExtra(Intent.EXTRA_STREAM, Uri.parse("content://example.org/file"))
            .putExtra(Intent.EXTRA_TEXT, "file");
        assertEquals("invalid", TaskEntry.consume(file).get("kind"));
        assertNull(TaskEntry.consume(new Intent(Intent.ACTION_SEND).setType("text/plain")
            .putExtra(Intent.EXTRA_TEXT, "old").addFlags(Intent.FLAG_ACTIVITY_LAUNCHED_FROM_HISTORY)));
        assertNull(TaskEntry.consume(new Intent(Intent.ACTION_MAIN)));
    }

    @Test
    public void installedShortcutsResolveToSupportedCommands() {
        Context context = InstrumentationRegistry.getInstrumentation().getTargetContext();
        ShortcutManager manager = context.getSystemService(ShortcutManager.class);
        Set<String> actual = new HashSet<>();
        for (ShortcutInfo item : manager.getManifestShortcuts()) {
            Intent intent = item.getIntent();
            assertEquals(MainActivity.class.getName(), intent.getComponent().getClassName());
            actual.add(TaskEntry.consume(intent).get("kind"));
            assertNull(TaskEntry.consume(intent));
        }
        assertEquals(new HashSet<>(Arrays.asList("new", "day", "search")), actual);
    }
}
