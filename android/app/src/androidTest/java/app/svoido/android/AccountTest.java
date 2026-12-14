package app.svoido.android;

import android.content.Context;
import io.flutter.FlutterInjector;
import io.flutter.embedding.engine.FlutterEngine;
import io.flutter.embedding.engine.dart.DartExecutor;
import io.flutter.plugin.common.MethodChannel;
import java.util.concurrent.CountDownLatch;
import java.util.concurrent.TimeUnit;
import java.util.concurrent.atomic.AtomicReference;
import androidx.test.platform.app.InstrumentationRegistry;
import com.yandex.authsdk.YandexAuthOptions;
import com.yandex.authsdk.YandexAuthSdk;
import java.io.File;
import java.nio.charset.StandardCharsets;
import java.nio.file.Files;
import java.util.Map;
import java.util.UUID;
import org.json.JSONObject;
import org.junit.Test;
import static org.junit.Assert.*;

public class AccountTest {
    private static final class DiskResponse extends javax.net.ssl.HttpsURLConnection {
        private final int status;
        private final String body, location;
        DiskResponse(java.net.URL url, int status, String body, String location) {
            super(url);
            this.status = status;
            this.body = body;
            this.location = location;
        }
        @Override public int getResponseCode() { return status; }
        @Override public String getHeaderField(String key) {
            return "Location".equals(key) ? location : null;
        }
        @Override public java.io.InputStream getInputStream() {
            return new java.io.ByteArrayInputStream(body.getBytes(StandardCharsets.UTF_8));
        }
        @Override public java.io.OutputStream getOutputStream() { return new java.io.ByteArrayOutputStream(); }
        @Override public void connect() {}
        @Override public void disconnect() {}
        @Override public boolean usingProxy() { return false; }
        @Override public String getCipherSuite() { return null; }
        @Override public java.security.cert.Certificate[] getLocalCertificates() { return null; }
        @Override public java.security.cert.Certificate[] getServerCertificates() { return null; }
    }

    @Test
    public void diskDownloadFollowsOnlyOneTrustedRedirectWithoutCredentials() {
        String file = "sv1-" + UUID.randomUUID() + "-1-1-" + DiskPackets.digest("data") + ".json";
        String target = "https://s1.storage.yandex.net/file?signature=test";
        for (String mode : new String[]{"ok", "loop", "api", "put", "missing",
                "http://s1.storage.yandex.net/file", "https://s1.storage.yandex.net.example.org/",
                "https://user@s1.storage.yandex.net/", "https://s1.storage.yandex.net:444/"}) {
            java.util.List<DiskResponse> requests = new java.util.ArrayList<>();
            DiskPackets client = new DiskPackets("synthetic", null, url -> {
                DiskResponse response;
                if (requests.isEmpty() && !mode.equals("api")) {
                    response = new DiskResponse(url, 200, "{\"href\":\"https://downloader.disk.yandex.ru/transfer\"}", null);
                } else if (requests.size() == 2 && mode.equals("ok")) {
                    assertEquals(target, url.toString());
                    response = new DiskResponse(url, 200, "data", null);
                } else {
                    String location = mode.startsWith("http") ? mode : mode.equals("missing") ? null : target;
                    response = new DiskResponse(url, 302, "", location);
                }
                requests.add(response);
                assertTrue(requests.size() <= 3);
                return response;
            });
            try {
                boolean put = mode.equals("put");
                String data = client.execute(put ? "putPacket" : "readPacket", file, put ? "data" : null);
                assertEquals("ok", mode);
                assertEquals("data", data);
            } catch (AccountError e) {
                assertNotEquals("ok", mode);
                assertEquals("diskResponse", e.getCode());
            }
            assertEquals(mode.equals("api") ? 1 : mode.equals("ok") || mode.equals("loop") ? 3 : 2, requests.size());
            for (int i = 0; i < requests.size(); i++) {
                assertFalse(requests.get(i).getInstanceFollowRedirects());
                assertEquals(i == 0 ? "OAuth synthetic" : null, requests.get(i).getRequestProperty("Authorization"));
            }
        }
    }

    @Test
    public void diskListingRetriesOnlyRejectedProjectionAndNeverAssumesEmpty() throws Exception {
        DiskPackets packets = new DiskPackets("synthetic", null);
        for (int status : new int[]{400, 406}) {
            java.util.List<String> urls = new java.util.ArrayList<>();
            String names = packets.listPages(url -> {
                urls.add(url);
                if (urls.size() == 1) throw YandexServiceKt.diskError(status, true);
                assertFalse(url.contains("fields="));
                String name = urls.size() == 2 ? "sv1-one" : "sv1-two";
                return "{\"_embedded\":{\"items\":[{\"name\":\"" + name + "\"}],\"total\":2}}";
            });
            assertEquals("[\"sv1-one\",\"sv1-two\"]", names);
            assertEquals(3, urls.size());
            assertTrue(urls.get(0).contains("fields="));
            assertTrue(urls.get(1).contains("offset=0"));
            assertTrue(urls.get(2).contains("offset=1"));
        }
        for (int status : new int[]{400, 401, 403, 404, 409, 423, 429, 503, 507}) {
            int[] calls = {0};
            try {
                packets.listPages(url -> {
                    calls[0]++;
                    throw YandexServiceKt.diskError(status, true);
                });
                fail("Failed listing must not become an empty journal");
            } catch (AccountError e) {
                assertEquals(Integer.valueOf(status), e.getStatus());
                assertEquals(status == 400 ? 2 : 1, calls[0]);
            }
        }
        assertEquals("expired", YandexServiceKt.diskError(401, true).getCode());
        assertEquals("network", YandexServiceKt.diskError(401, false).getCode());
        assertEquals("denied", YandexServiceKt.diskError(403, true).getCode());
        assertEquals("diskMissing", YandexServiceKt.diskError(404, true).getCode());
        assertEquals("unavailable", YandexServiceKt.diskError(503, true).getCode());
    }

    @Test
    public void enforcesLocalDataAndNetworkPolicy() throws Exception {
        Context context = InstrumentationRegistry.getInstrumentation().getTargetContext();
        assertFalse(android.security.NetworkSecurityPolicy.getInstance().isCleartextTrafficPermitted());
        assertEquals(0, context.getApplicationInfo().flags & android.content.pm.ApplicationInfo.FLAG_ALLOW_BACKUP);
        android.content.pm.PackageManager pm = context.getPackageManager();
        for (Class<?> receiver : new Class<?>[]{DayWidget.class, ReminderReceiver.class}) {
            assertFalse(pm.getReceiverInfo(new android.content.ComponentName(context, receiver), 0).exported);
        }
        assertFalse(pm.resolveContentProvider(context.getPackageName() + ".viewer", 0).exported);
    }

    @Test
    public void launchesBackgroundEntryWithoutAnActivity() throws Exception {
        android.app.Instrumentation instrumentation = InstrumentationRegistry.getInstrumentation();
        Context context = instrumentation.getTargetContext().getApplicationContext();
        CountDownLatch complete = new CountDownLatch(1);
        AtomicReference<FlutterEngine> engine = new AtomicReference<>();
        AtomicReference<String> status = new AtomicReference<>();
        instrumentation.runOnMainSync(() -> {
            io.flutter.embedding.engine.loader.FlutterLoader loader = FlutterInjector.instance().flutterLoader();
            loader.startInitialization(context);
            loader.ensureInitializationComplete(context, new String[]{"--enable-impeller=false","--enable-software-rendering"});
            FlutterEngine flutter = new FlutterEngine(context);
            engine.set(flutter);
            MethodChannel channel = new MethodChannel(flutter.getDartExecutor().getBinaryMessenger(),
                "app.svoido.android/yandex");
            channel.setMethodCallHandler((call, reply) -> {
                if (call.method.equals("start")) {
                    // Signed out. No workspace should be opened or sent.
                    status.set("started");
                    reply.success(null);
                } else if (call.method.equals("complete")) {
                    reply.success(null);
                    complete.countDown();
                } else {
                    status.set("unexpected");
                    reply.notImplemented();
                }
            });
            flutter.getDartExecutor().executeDartEntrypoint(
                new DartExecutor.DartEntrypoint(loader.findAppBundlePath(), "backgroundSync"));
        });
        try {
            assertTrue(complete.await(35, TimeUnit.SECONDS));
            assertEquals("started", status.get());
        } finally {
            instrumentation.runOnMainSync(() -> engine.get().destroy());
        }
    }

    @Test
    public void schedulesOnlyOneJobAndCancelsOnDisable() throws Exception {
        Context context = InstrumentationRegistry.getInstrumentation().getTargetContext();
        SyncSchedule schedule = SyncSchedule.INSTANCE;
        androidx.work.WorkManager work = androidx.work.WorkManager.getInstance(context);
        String owner = UUID.randomUUID().toString();
        try {
            schedule.configure(context, owner, true, true);
            assertTrue(schedule.enabled(context, owner));
            assertFalse(schedule.enabled(context, "different"));
            assertEquals("true", schedule.settings(context, owner).get("wifi"));
            schedule.configure(context, owner, true, false);
            assertNull(schedule.network(context));
            assertEquals(1L, work.getWorkInfosForUniqueWork(SyncSchedule.NAME).get().stream()
                .filter(item -> !item.getState().isFinished()).count());
        } finally {
            schedule.configure(context, owner, false, true);
        }
        assertFalse(schedule.enabled(context, owner));
        assertTrue(work.getWorkInfosForUniqueWork(SyncSchedule.NAME).get().stream()
            .allMatch(item -> item.getState().isFinished()));
    }

    @Test
    public void encryptedSessionSurvivesReopenAndHandlesRevocation() throws Exception {
        Context context = InstrumentationRegistry.getInstrumentation().getTargetContext();
        YandexAuthOptions options = new YandexAuthOptions(context);
        assertNotNull(YandexAuthSdk.create(options).getContract());
        String alias = "test." + UUID.randomUUID();
        String sample = UUID.randomUUID().toString();
        AccountVault vault = new AccountVault(context, alias);
        long[] now = {1000L};
        String[] error = {null};
        JSONObject profile = new JSONObject().put("id", "42").put("display_name", "Tester");
        JSONObject folder = new JSONObject().put("type", "dir");
        YandexService service = new YandexService(vault, "test", (url, value) -> {
            assertEquals(sample, value);
            if (url.equals(YandexApi.PROFILE)) return profile;
            assertEquals(YandexApi.DISK, url);
            if (error[0] != null) throw new AccountError(error[0]);
            return folder;
        }, () -> now[0]);
        try {
            assertEquals("local", service.status().get("state"));
            Map<String, String> summary = service.connect(sample, 60);
            assertEquals("Tester", summary.get("name"));
            assertEquals(3, summary.size());
            profile.put("display_name", "  ").put("real_name", " Ada ").put("default_avatar_id", "123/test-id");
            assertEquals("Ada", service.connect(sample, 60).get("name"));
            assertEquals("123/test-id", service.status().get("avatar"));
            String owner = summary.get("account");
            android.graphics.Bitmap bitmap = android.graphics.Bitmap.createBitmap(2, 2, android.graphics.Bitmap.Config.ARGB_8888);
            java.io.ByteArrayOutputStream image = new java.io.ByteArrayOutputStream();
            bitmap.compress(android.graphics.Bitmap.CompressFormat.PNG, 100, image);
            Map<String, String> cached = service.photo(owner, "123/test-id", id -> image.toByteArray());
            YandexService reopened = new YandexService(new AccountVault(context, alias), "test",
                (url, value) -> profile, () -> now[0]);
            assertEquals(cached, reopened.photo(owner, "123/test-id", id -> { throw new AssertionError("offline"); }));
            try {
                reopened.photo("other", "123/test-id", id -> image.toByteArray());
                fail("Wrong owner read a portrait");
            } catch (AccountError e) {
                assertEquals("wrongAccount", e.getCode());
            }
            profile.put("real_name", "Alex 🌙");
            assertEquals("Alex 🌙", service.refresh(owner).get("name"));
            profile.put("id", "43");
            try {
                service.refresh(owner);
                fail("Identity changed during profile refresh");
            } catch (AccountError e) {
                assertEquals("wrongAccount", e.getCode());
            }
            profile.put("id", "42");
            profile.put("is_avatar_empty", true);
            assertNull(service.refresh(owner).get("avatar"));
            assertFalse(vault.read().has("photo"));
            assertNull(service.connect(sample, 60).get("avatar"));
            profile.put("is_avatar_empty", false).put("default_avatar_id", "../invalid");
            assertNull(service.connect(sample, 60).get("avatar"));
            assertEquals(DiskPackets.digest("42"), summary.get("account"));
            assertTrue(DiskPackets.transferAllowed(new java.net.URL("https://downloader.disk.yandex.ru/download")));
            assertFalse(DiskPackets.transferAllowed(new java.net.URL("https://disk.yandex.ru.example.org/")));
            try {
                service.packet("listPackets", "other", null, null);
                fail("Must reject a different account before network access");
            } catch (AccountError e) {
                assertEquals("wrongAccount", e.getCode());
            }
            File file = new File(context.getNoBackupFilesDir(), alias);
            byte[] raw = Files.readAllBytes(file.toPath());
            assertFalse(new String(raw, StandardCharsets.ISO_8859_1).contains(sample));
            assertEquals(sample, new AccountVault(context, alias).read().getString("token"));
            assertEquals("ok", service.checkDisk().get("disk"));
            for (String reason : new String[]{"network", "denied"}) {
                error[0] = reason;
                try {
                    service.checkDisk();
                    fail("Expected access error");
                } catch (AccountError e) {
                    assertEquals(reason, e.getCode());
                }
                assertEquals("connected", service.status().get("state"));
            }
            now[0] += 60000;
            assertEquals("expired", service.status().get("state"));
            service.connect(sample, Long.MAX_VALUE);
            error[0] = "expired";
            assertEquals("expired", service.checkDisk().get("state"));
            assertFalse(file.exists());
            service.connect(sample, 60);
            assertEquals("local", service.disconnect().get("state"));
            assertNull(vault.read());
        } finally {
            vault.clear();
        }
    }
}
