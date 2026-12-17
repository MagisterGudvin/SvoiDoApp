package app.svoido.android;

import android.content.Context;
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
}
