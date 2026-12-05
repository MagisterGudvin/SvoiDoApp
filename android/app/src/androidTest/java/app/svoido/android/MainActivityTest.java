package app.svoido.android;

import android.content.Intent;
import androidx.test.rule.ActivityTestRule;
import dev.flutter.plugins.integration_test.FlutterTestRunner;
import org.junit.Rule;
import org.junit.runner.RunWith;

@RunWith(FlutterTestRunner.class)
public class MainActivityTest {
    @Rule
    public final ActivityTestRule<MainActivity> activity =
            new ActivityTestRule<MainActivity>(MainActivity.class, true, false) {
                @Override
                protected Intent getActivityIntent() {
                    // Headless CI has no hardware GPU. Use Flutter's CPU rasterizer for this test.
                    return new Intent(Intent.ACTION_MAIN)
                            .putExtra("enable-impeller", false)
                            .putExtra("enable-software-rendering", true);
                }
            };
}
