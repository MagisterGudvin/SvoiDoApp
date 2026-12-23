package app.svoido.android;

import android.app.Notification;
import android.app.NotificationManager;
import android.content.Context;
import android.content.Intent;
import android.net.Uri;
import java.text.SimpleDateFormat;
import java.util.Date;
import java.util.Locale;
import android.content.SharedPreferences;
import android.service.notification.StatusBarNotification;
import androidx.test.platform.app.InstrumentationRegistry;
import java.util.Collections;
import java.util.HashMap;
import java.util.Map;
import org.json.JSONObject;
import org.junit.Test;
import static org.junit.Assert.*;

public class ReminderTest {
    private Notification waitForTimer(Context context, int action) throws Exception {
        NotificationManager manager = context.getSystemService(NotificationManager.class);
        for (int i = 0; i < 100; i++) {
            boolean found = false;
            for (StatusBarNotification status : manager.getActiveNotifications()) {
                Notification n = status.getNotification();
                if (!context.getString(R.string.focus_name).equals(
                        n.extras.getString(Notification.EXTRA_TITLE))) continue;
                found = true;
                if (action != 0 && n.actions != null && n.actions.length > 0 &&
                        context.getString(action).contentEquals(n.actions[0].title)) return n;
            }
            if (action == 0 && !found) return null;
            Thread.sleep(100);
        }
        throw new AssertionError("Missing timer transition for " + action);
    }

    @Test
    public void timerNotificationControlsAndExpiry() throws Exception {
        Context context = InstrumentationRegistry.getInstrumentation().getTargetContext();
        FocusTimer timer = new FocusTimer(context);
        timer.run("stop", "", 0);
        try {
            timer.run("start", "notice", 1);
            Notification running = waitForTimer(context, R.string.focus_pause);
            assertNotNull(running.contentIntent);
            assertTrue((running.flags & Notification.FLAG_ONGOING_EVENT) != 0);
            running.actions[0].actionIntent.send();
            Notification paused = waitForTimer(context, R.string.focus_resume);
            assertEquals(false, timer.run("state", "notice", 0).get("running"));
            paused.actions[0].actionIntent.send();
            waitForTimer(context, R.string.focus_pause);
            assertEquals(true, timer.run("state", "notice", 0).get("running"));
            // Advance the persisted elapsed time instead of waiting a minute.
            context.getSharedPreferences("focus", Context.MODE_PRIVATE).edit()
                .putLong("elapsed", 60000L).commit();
            timer.run("end", "notice", 0);
            Notification done = waitForTimer(context, R.string.focus_stop);
            assertEquals(1, done.actions.length);
            assertEquals(context.getString(R.string.focus_done),
                done.extras.getCharSequence(Notification.EXTRA_TEXT).toString());
            done.actions[0].actionIntent.send();
            waitForTimer(context, 0);
            assertTrue(timer.run("state", "", 0).isEmpty());
        } finally {
            timer.run("stop", "", 0);
        }
    }

    @Test
    public void repeatedStartKeepsThePausedSession() {
        Context context = InstrumentationRegistry.getInstrumentation().getTargetContext();
        FocusTimer timer = new FocusTimer(context);
        timer.run("stop", "", 0);
        try {
            timer.run("start", "one", 30);
            timer.run("pause", "one", 0);
            SharedPreferences focus = context.getSharedPreferences("focus", Context.MODE_PRIVATE);
            assertFalse(focus.contains("title"));
            focus.edit().putString("title", "legacy").apply();
            context.getSharedPreferences("planner_widgets", Context.MODE_PRIVATE)
                .edit().putString("17", "legacy").commit();
            new ReminderReceiver().onReceive(context, new Intent(Intent.ACTION_MY_PACKAGE_REPLACED));
            assertTrue(context.getSharedPreferences("planner_widgets", Context.MODE_PRIVATE).getAll().isEmpty());
            assertFalse(focus.contains("title"));
            Map<String, Object> again = timer.run("start", "one", 5);
            assertEquals(false, again.get("running"));
            assertEquals(1800000L, again.get("length"));
            assertEquals("one", timer.run("start", "two", 10).get("id"));
        } finally {
            timer.run("stop", "one", 0);
        }
    }

    @Test
    public void oneHourReminderIsSilentUntilDueAndDeliveredOnce() throws Exception {
        Context context = InstrumentationRegistry.getInstrumentation().getTargetContext();
        SharedPreferences cache = context.getSharedPreferences("scheduled", Context.MODE_PRIVATE);
        NotificationManager manager = context.getSystemService(NotificationManager.class);
        String id = "future-test";
        long start = System.currentTimeMillis();
        long due = (start / 60000 + 60) * 60000;
        long[] clock = {start};
        Reminders reminders = new Reminders(context, () -> clock[0]);
        Map<String,String> row = new HashMap<>();
        row.put("id", id);
        row.put("title", "Buy milk");
        row.put("label", "Напоминание");
        row.put("time", new SimpleDateFormat("yyyy-MM-dd'T'HH:mm", Locale.US).format(new Date(due)));
        row.put("open", "Open");
        row.put("start", "Start task");
        row.put("finish", "Complete");
        row.put("snooze", "Snooze");
        try {
            String channel = "task_reminders";
            android.app.NotificationChannel before = manager.getNotificationChannel(channel);
            reminders.sync(Collections.singletonList(row));
            reminders.sync(Collections.singletonList(row));
            reminders.restore();
            JSONObject entry = new JSONObject(cache.getString(id, "{}"));
            Intent fire = new Intent("fire").setData(new Uri.Builder().scheme("svoido")
                .authority("alarm").appendPath(id).appendPath(entry.getString("token")).build());
            clock[0] = due - 1;
            reminders.receive(fire);
            assertFalse(new JSONObject(cache.getString(id, "{}")).optBoolean("sent"));
            assertEquals(before, manager.getNotificationChannel(channel));
            for (StatusBarNotification active : manager.getActiveNotifications()) {
                assertNotEquals(id, active.getTag());
            }
            clock[0] = due;
            reminders.receive(fire);
            assertTrue(new JSONObject(cache.getString(id, "{}")).optBoolean("sent"));
            Notification notification = null;
            for (int i = 0; i < 50 && notification == null; i++) {
                Thread.sleep(100);
                for (StatusBarNotification active : manager.getActiveNotifications()) {
                    if (id.equals(active.getTag())) notification = active.getNotification();
                }
            }
            assertNotNull(notification);
            assertEquals("Start task", notification.actions[2].title.toString());
            assertEquals("Buy milk", notification.extras.getString(Notification.EXTRA_TITLE));
            manager.cancel(id, 1);
            reminders.receive(fire);
            Thread.sleep(300);
            for (StatusBarNotification active : manager.getActiveNotifications()) {
                assertNotEquals(id, active.getTag());
            }
        } finally {
            reminders.sync(Collections.emptyList());
        }
    }

    @Test
    public void postsRestoredAlarmAndSnoozes() throws Exception {
        Context context = InstrumentationRegistry.getInstrumentation().getTargetContext();
        SharedPreferences cache = context.getSharedPreferences("scheduled", Context.MODE_PRIVATE);
        assertTrue("Use a fresh emulator", cache.getAll().isEmpty());
        Reminders reminders = new Reminders(context);
        String id = "alarm-test";
        Map<String,String> row = new HashMap<>();
        row.put("id", id);
        row.put("title", "Test reminder");
        row.put("label", "Reminder");
        row.put("time", "2020-01-01T10:00");
        row.put("open", "Open");
        row.put("finish", "Complete");
        row.put("snooze", "Snooze");
        try {
            reminders.sync(Collections.singletonList(row));
            assertTrue(reminders.enabled());
            new ReminderReceiver().onReceive(context, new Intent(Intent.ACTION_BOOT_COMPLETED));
            NotificationManager manager = context.getSystemService(NotificationManager.class);
            Notification notification = null;
            for (int i = 0; i < 120 && notification == null; i++) {
                Thread.sleep(250);
                for (StatusBarNotification active : manager.getActiveNotifications()) {
                    if (id.equals(active.getTag())) notification = active.getNotification();
                }
            }
            assertNotNull("Missing system notification", notification);
            assertEquals(3, notification.actions.length);
            assertEquals("Complete", notification.actions[0].title.toString());
            assertEquals("Snooze", notification.actions[1].title.toString());
            assertEquals("Open", notification.actions[2].title.toString());
            assertNotNull(notification.contentIntent);
            notification.actions[1].actionIntent.send();
            for (int i = 0; i < 50; i++) {
                JSONObject saved = new JSONObject(cache.getString(id, "{}"));
                if (saved.optLong("later") > System.currentTimeMillis() + 540000) {
                    assertFalse(saved.getBoolean("sent"));
                    return;
                }
                Thread.sleep(100);
            }
            fail("Snooze was not scheduled");
        } finally {
            reminders.sync(Collections.emptyList());
            assertFalse(cache.contains(id));
        }
    }
}
