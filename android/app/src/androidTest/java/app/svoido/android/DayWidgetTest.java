package app.svoido.android;

import android.content.Context;
import android.content.res.Configuration;
import android.graphics.Bitmap;
import android.graphics.Canvas;
import java.io.File;
import java.io.FileOutputStream;
import java.io.IOException;
import java.util.ArrayList;
import java.util.List;
import android.view.View;
import android.view.ViewGroup;
import android.widget.FrameLayout;
import android.widget.TextView;
import androidx.test.platform.app.InstrumentationRegistry;
import java.util.Collections;
import java.util.HashMap;
import java.util.Map;
import org.junit.Test;
import static org.junit.Assert.*;

public class DayWidgetTest {
    @Test
    public void listPanelReservesRoomForScaledTextAndTapTargets() throws Exception {
        Context base = InstrumentationRegistry.getInstrumentation().getTargetContext();
        Configuration config = new Configuration(base.getResources().getConfiguration());
        config.fontScale = 2f;
        Context c = base.createConfigurationContext(config);
        org.json.JSONObject list = new org.json.JSONObject().put("kind", "list").put("rows", 7);
        org.json.JSONObject compact = new org.json.JSONObject(list.toString()).put("compact", true);
        List<Map<String,String>> rows = Collections.nCopies(7, Collections.singletonMap("text", "Проверка"));
        InstrumentationRegistry.getInstrumentation().runOnMainSync(() -> {
            View view = PlannerWidget.render(c, 1, list, "Список", rows, "view/inbox", 208,
                null, Collections.emptyMap()).apply(c, new FrameLayout(c));
            ViewGroup group = view.findViewById(R.id.panel_content);
            assertEquals(3, group.getChildCount());
            PlannerWidget.render(c, 1, compact, "Список", rows, "view/inbox", 208,
                null, Collections.emptyMap()).reapply(c, view);
            assertEquals(4, group.getChildCount());
        });
    }

    @Test
    public void plannerPanelsInflateAndResizeWithoutStaleActions() throws Exception {
        Context c = InstrumentationRegistry.getInstrumentation().getTargetContext();
        org.json.JSONObject week = new org.json.JSONObject().put("kind", "week");
        org.json.JSONObject list = new org.json.JSONObject().put("kind", "list").put("rows", 2);
        org.json.JSONObject focus = new org.json.JSONObject().put("kind", "focus");
        Map<String,String> row = new HashMap<>();
        row.put("text", "Проверка");
        row.put("short", "1 · 2");
        List<Map<String,String>> rows = Collections.nCopies(7, row);
        Map<String,Object> clock = new HashMap<>();
        clock.put("elapsed", 1000L);
        clock.put("length", 60000L);
        clock.put("running", false);
        InstrumentationRegistry.getInstrumentation().runOnMainSync(() -> {
            FrameLayout host = new FrameLayout(c);
            View view = PlannerWidget.render(c, 1, week, "Неделя", rows, "view/planned", 400,
                null, Collections.emptyMap()).apply(c, host);
            ViewGroup group = view.findViewById(R.id.panel_content);
            assertEquals(7, group.getChildCount());
            PlannerWidget.render(c, 1, week, "Неделя", rows, "view/planned", 128,
                null, Collections.emptyMap()).reapply(c, view);
            assertEquals(3, group.getChildCount());
            PlannerWidget.render(c, 1, list, "Список", rows, "view/inbox", 240,
                null, Collections.emptyMap()).reapply(c, view);
            assertEquals(2, group.getChildCount());
            PlannerWidget.render(c, 1, focus, "Фокус", rows, "focus/a", 180,
                new FocusTimer(c), clock).reapply(c, view);
            assertEquals(View.VISIBLE, view.findViewById(R.id.panel_clock).getVisibility());
            assertTrue(view.findViewById(R.id.panel_pause).isClickable());
            assertTrue(view.findViewById(R.id.panel_stop).isClickable());
            PlannerWidget.render(c, 1, focus, "Фокус", Collections.emptyList(), "day", 180,
                null, Collections.emptyMap()).reapply(c, view);
            assertEquals(View.GONE, view.findViewById(R.id.panel_clock).getVisibility());
            assertEquals(0, group.getChildCount());
        });
    }

    @Test
    public void launcherInflatesActionsAndReplacesOldRows() {
        Context context = InstrumentationRegistry.getInstrumentation().getTargetContext();
        Map<String, Object> panel = new HashMap<>();
        panel.put("title", "Мой день");
        panel.put("day", "2026-01-01");
        panel.put("finish", "Выполнить");
        panel.put("add", "Добавить");
        panel.put("empty", "Нет задач");
        panel.put("important", "Важно");
        Map<String, String> task = new HashMap<>();
        task.put("title", "Купить хлеб");
        task.put("important", "true");
        task.put("id", "one");
        panel.put("rows", Collections.nCopies(4, task));
        InstrumentationRegistry.getInstrumentation().runOnMainSync(() -> {
            View view = DayWidget.render(context, panel).apply(context, new FrameLayout(context));
            ViewGroup rows = view.findViewById(R.id.day_rows);
            assertEquals(3, rows.getChildCount());
            float density = context.getResources().getDisplayMetrics().density;
            int width = Math.round(250 * density);
            int height = Math.round(210 * density);
            view.measure(View.MeasureSpec.makeMeasureSpec(width, View.MeasureSpec.EXACTLY),
                    View.MeasureSpec.makeMeasureSpec(height, View.MeasureSpec.EXACTLY));
            view.layout(0, 0, width, height);
            int target = Math.round(48 * density);
            assertTrue(rows.getHeight() >= target * 3);
            for (int i = 0; i < rows.getChildCount(); ++i) {
                View row = rows.getChildAt(i);
                assertTrue(row.getBottom() <= rows.getHeight());
                for (int id : new int[] {R.id.day_finish, R.id.day_task, R.id.day_star}) {
                    View action = row.findViewById(id);
                    assertTrue(action.getWidth() >= target);
                    assertTrue(action.getHeight() >= target);
                }
            }
            assertTrue(view.findViewById(R.id.day_add).hasOnClickListeners());
            assertTrue(view.findViewById(R.id.day_finish).hasOnClickListeners());
            assertTrue(view.findViewById(R.id.day_task).hasOnClickListeners());
            assertEquals("Купить хлеб", ((TextView)view.findViewById(R.id.day_task)).getText().toString());
            assertEquals(View.VISIBLE, view.findViewById(R.id.day_star).getVisibility());
            panel.put("rows", Collections.emptyList());
            DayWidget.render(context, panel).reapply(context, view);
            assertEquals(0, rows.getChildCount());
            assertEquals(View.VISIBLE, view.findViewById(R.id.day_empty).getVisibility());
        });
    }

    @Test
    public void compactAndTallWidgetsUseTheAvailableRows() {
        Context base = InstrumentationRegistry.getInstrumentation().getTargetContext();
        Map<String, Object> panel = new HashMap<>();
        panel.put("language", "ru");
        panel.put("title", "Мой день");
        panel.put("day", "2030-01-20");
        panel.put("finish", "Выполнить");
        panel.put("add", "Добавить задачу");
        panel.put("empty", "Нет задач");
        panel.put("important", "Важно");
        List<Map<String, String>> tasks = new ArrayList<>();
        for (String name : new String[]{"Подготовить презентацию", "Купить билеты",
                "Тренировка", "Позвонить родителям", "Забрать заказ", "Проверить почту"}) {
            Map<String, String> task = new HashMap<>();
            task.put("title", name);
            task.put("id", "test-" + tasks.size());
            task.put("important", String.valueOf(tasks.size() == 1));
            if (tasks.isEmpty()) task.put("time", "16:00");
            tasks.add(task);
        }
        panel.put("rows", tasks);
        InstrumentationRegistry.getInstrumentation().runOnMainSync(() -> {
            for (boolean dark : new boolean[]{false, true}) {
                Configuration cfg = new Configuration(base.getResources().getConfiguration());
                cfg.uiMode = (cfg.uiMode & ~Configuration.UI_MODE_NIGHT_MASK) |
                        (dark ? Configuration.UI_MODE_NIGHT_YES : Configuration.UI_MODE_NIGHT_NO);
                Context context = base.createConfigurationContext(cfg);
                float density = context.getResources().getDisplayMetrics().density;
                for (int n : new int[]{1, 3, 6}) {
                    View root = DayWidget.render(context, panel, n).apply(context, new FrameLayout(context));
                    int w = Math.round((n == 1 ? 210 : 344) * density);
                    int h = Math.round((66 + 48 * n) * density);
                    root.measure(View.MeasureSpec.makeMeasureSpec(w, View.MeasureSpec.EXACTLY),
                            View.MeasureSpec.makeMeasureSpec(h, View.MeasureSpec.EXACTLY));
                    root.layout(0, 0, w, h);
                    ViewGroup rows = root.findViewById(R.id.day_rows);
                    assertEquals(n, rows.getChildCount());
                    assertTrue(rows.getChildAt(n - 1).getBottom() <= rows.getHeight());
                    TextView time = root.findViewById(R.id.day_time);
                    assertEquals("16:00", time.getText().toString());
                    assertTrue(time.hasOnClickListeners());
                    assertTrue(time.getHeight() >= Math.round(48 * density));
                    assertEquals(View.GONE, root.findViewById(R.id.day_star).getVisibility());
                    assertTrue(root.findViewById(R.id.day_task).getWidth() >= Math.round(48 * density));
                    if (n == 3) {
                        Bitmap image = Bitmap.createBitmap(w, h, Bitmap.Config.ARGB_8888);
                        root.draw(new Canvas(image));
                        String name = dark ? "widget-dark.png" : "widget-light.png";
                        try (FileOutputStream out = new FileOutputStream(new File(base.getCacheDir(), name))) {
                            assertTrue(image.compress(Bitmap.CompressFormat.PNG, 100, out));
                        } catch (IOException error) {
                            throw new AssertionError(error);
                        } finally {
                            image.recycle();
                        }
                    }
                }
            }
        });
    }
}
