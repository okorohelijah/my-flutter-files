package dev.flutter.check.copier;

import android.app.Activity;
import android.content.ClipData;
import android.content.ClipboardManager;
import android.os.Bundle;
import android.util.Log;
import android.view.Gravity;
import android.widget.Button;
import android.widget.LinearLayout;
import android.widget.TextView;
import java.text.SimpleDateFormat;
import java.util.Date;
import java.util.Locale;

/**
 * Companion app with a distinct package ID/UID that writes plain text to the
 * clipboard. Android suppresses clipboard access notifications when an app
 * reads its own clip, so testing cross-app Paste requires copying from a
 * separate app such as this one.
 */
public final class CopierActivity extends Activity {
  private static final String TAG = "ClipboardCopier";

  private TextView status;

  @Override
  protected void onCreate(Bundle savedInstanceState) {
    super.onCreate(savedInstanceState);

    int pad = Math.round(24 * getResources().getDisplayMetrics().density);
    LinearLayout root = new LinearLayout(this);
    root.setOrientation(LinearLayout.VERTICAL);
    root.setGravity(Gravity.CENTER);
    root.setPadding(pad, pad, pad, pad);

    status = new TextView(this);
    status.setTextSize(20);
    status.setGravity(Gravity.CENTER);
    root.addView(status);

    Button copyHello = new Button(this);
    copyHello.setText("Copy \"hello\"");
    copyHello.setOnClickListener(v -> writeClip("hello"));
    root.addView(copyHello);

    Button copyLong = new Button(this);
    copyLong.setText("Copy \"Hello Flutter\"");
    copyLong.setOnClickListener(v -> writeClip("Hello Flutter"));
    root.addView(copyLong);

    setContentView(root);
  }

  @Override
  protected void onResume() {
    super.onResume();
    writeClip("hello");
  }

  @Override
  public void onWindowFocusChanged(boolean hasFocus) {
    super.onWindowFocusChanged(hasFocus);
    if (hasFocus) {
      writeClip("hello");
    }
  }

  private void writeClip(String text) {
    String stamp = new SimpleDateFormat("HH:mm:ss.SSS", Locale.US).format(new Date());
    ClipData clip = ClipData.newPlainText("copier@" + stamp, text);
    ClipboardManager clipboard = getSystemService(ClipboardManager.class);
    if (clipboard != null) {
      clipboard.setPrimaryClip(clip);
    }
    Log.i(TAG, "COPY text=\"" + text + "\" label=copier@" + stamp);
    status.setText("Clipboard Copier\n\nCopied \"" + text + "\" at " + stamp + "\n\nSwitch to the Checklist app and tap Paste.");
  }
}
