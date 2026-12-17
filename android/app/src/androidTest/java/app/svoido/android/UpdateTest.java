package app.svoido.android;

import android.content.Context;
import android.content.pm.PackageInfo;
import android.content.pm.PackageManager;
import androidx.test.platform.app.InstrumentationRegistry;
import org.json.JSONArray;
import org.json.JSONObject;
import org.junit.Test;
import static org.junit.Assert.*;

public class UpdateTest {
    private JSONObject release(int code) throws Exception {
        String name = "SvoiDo-0.13.7-" + code + "-beta.apk";
        String tag = "v0.13.7-beta." + code;
        JSONObject asset = new JSONObject().put("name", name).put("state", "uploaded")
            .put("browser_download_url", "https://github.com/MagisterGudvin/SvoiDoApp/releases/download/" + tag + "/" + name)
            .put("size", 65000000).put("digest", "sha256:0123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdef");
        return new JSONObject().put("draft", false).put("tag_name", tag)
            .put("assets", new JSONArray().put(asset));
    }

    @Test public void onlyNewerPublishedReleasesWithTrustedAssets() throws Exception {
        JSONObject item = release(29);
        JSONArray list = new JSONArray().put(release(27)).put(release(30).put("draft", true))
            .put(item).put(release(28));
        assertEquals(29, AppUpdatesKt.latestApk(list, 26).getCode());
        assertNull(AppUpdatesKt.latestApk(list, 29));
        JSONObject asset = item.getJSONArray("assets").getJSONObject(0);
        asset.put("browser_download_url", "https://example.org/update.apk");
        assertEquals(28, AppUpdatesKt.latestApk(list, 26).getCode());
        JSONObject invalid = release(31);
        invalid.getJSONArray("assets").getJSONObject(0).remove("digest");
        assertNull(AppUpdatesKt.latestApk(new JSONArray().put(invalid), 26));
    }

    @Test public void requiresMatchingPackageAndSigner() throws Exception {
        Context context = InstrumentationRegistry.getInstrumentation().getTargetContext();
        PackageManager pm = context.getPackageManager();
        int flags = PackageManager.GET_SIGNING_CERTIFICATES;
        PackageInfo current = pm.getPackageInfo(context.getPackageName(), flags);
        PackageInfo next = pm.getPackageArchiveInfo(context.getApplicationInfo().sourceDir, flags);
        long code = current.getLongVersionCode() + 1;
        ReleaseApk candidate = new ReleaseApk(current.versionName, code, "", 0, "");
        assertFalse(AppUpdatesKt.validUpdate(current, next, candidate));
        next.setLongVersionCode(code);
        assertTrue(AppUpdatesKt.validUpdate(current, next, candidate));
        next.packageName = "other";
        assertFalse(AppUpdatesKt.validUpdate(current, next, candidate));
        next.packageName = current.packageName;
        next.signingInfo = pm.getPackageInfo("android", flags).signingInfo;
        assertFalse(AppUpdatesKt.validUpdate(current, next, candidate));
    }
}
