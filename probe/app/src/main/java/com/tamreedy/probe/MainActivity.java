package com.tamreedy.probe;

import android.app.Activity;
import android.os.Bundle;
import android.widget.TextView;

/** Smallest possible app: no libraries, no Flutter. Used to test APK installs. */
public class MainActivity extends Activity {
    @Override
    protected void onCreate(Bundle savedInstanceState) {
        super.onCreate(savedInstanceState);
        TextView text = new TextView(this);
        text.setText("Tamreedy probe: this APK installed and runs.\n\n"
                + "Android " + android.os.Build.VERSION.RELEASE
                + " (API " + android.os.Build.VERSION.SDK_INT + ")\n"
                + "ABI: " + android.os.Build.SUPPORTED_ABIS[0]);
        text.setTextSize(18);
        text.setPadding(48, 96, 48, 48);
        setContentView(text);
    }
}
