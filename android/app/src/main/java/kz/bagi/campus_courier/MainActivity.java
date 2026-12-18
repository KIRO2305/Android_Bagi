package kz.bagi.campus_courier;

import android.app.Activity;
import android.content.Intent;
import android.content.SharedPreferences;
import android.graphics.Bitmap;
import android.net.Uri;
import android.provider.MediaStore;
import android.util.Base64;
import java.io.ByteArrayOutputStream;
import java.util.HashMap;
import io.flutter.embedding.android.FlutterActivity;
import io.flutter.embedding.engine.FlutterEngine;
import io.flutter.plugin.common.MethodChannel;

public class MainActivity extends FlutterActivity {
    private MethodChannel.Result cameraResult;
    @Override public void configureFlutterEngine(FlutterEngine engine) {
        super.configureFlutterEngine(engine);
        SharedPreferences prefs = getSharedPreferences("campus_state", MODE_PRIVATE);
        new MethodChannel(engine.getDartExecutor().getBinaryMessenger(), "campus/device")
            .setMethodCallHandler((call, result) -> {
                try {
                    switch (call.method) {
                        case "readAll":
                            result.success(new HashMap<>(prefs.getAll()));
                            break;
                        case "write":
                            String key = call.argument("key");
                            Object value = call.argument("value");
                            SharedPreferences.Editor editor = prefs.edit();
                            if (value instanceof Boolean) editor.putBoolean(key, (Boolean)value);
                            else if (value instanceof Integer) editor.putInt(key, (Integer)value);
                            else if (value instanceof Long) editor.putLong(key, (Long)value);
                            else if (value instanceof String) editor.putString(key, (String)value);
                            else { result.error("TYPE", "Unsupported preference", null); break; }
                            result.success(editor.commit());
                            break;
                        case "route":
                            String address = call.argument("address");
                            startActivity(new Intent(Intent.ACTION_VIEW, Uri.parse("https://www.google.com/maps/dir/?api=1&destination=" + Uri.encode(address))));
                            result.success(true);
                            break;
                        case "photo":
                            if (cameraResult != null) { result.error("BUSY", "Camera is busy", null); break; }
                            cameraResult = result;
                            try { startActivityForResult(new Intent(MediaStore.ACTION_IMAGE_CAPTURE), 71); }
                            catch (Exception e) { cameraResult = null; result.error("CAMERA", e.toString(), null); }
                            break;
                        default: result.notImplemented();
                    }
                } catch (Exception e) { result.error("NATIVE", e.toString(), null); }
            });
    }
    @Override protected void onActivityResult(int request, int code, Intent data) {
        super.onActivityResult(request, code, data);
        if (request != 71 || cameraResult == null) return;
        MethodChannel.Result result = cameraResult;
        cameraResult = null;
        if (code != Activity.RESULT_OK || data == null || data.getExtras() == null) { result.success(null); return; }
        Object value = data.getExtras().get("data");
        if (!(value instanceof Bitmap)) { result.error("CAMERA", "No image received", null); return; }
        ByteArrayOutputStream bytes = new ByteArrayOutputStream();
        ((Bitmap)value).compress(Bitmap.CompressFormat.JPEG, 75, bytes);
        result.success(Base64.encodeToString(bytes.toByteArray(), Base64.NO_WRAP));
    }
}
