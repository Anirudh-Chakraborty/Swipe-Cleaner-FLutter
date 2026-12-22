package com.example.swipe_cleaner;

import static android.Manifest.permission.*;
import static android.content.pm.PackageManager.PERMISSION_GRANTED;
import static android.os.Build.VERSION.SDK_INT;

import android.content.Intent;
import android.net.Uri;
import android.provider.Settings;

import androidx.activity.result.ActivityResultLauncher;
import androidx.activity.result.contract.ActivityResultContracts;

import java.util.concurrent.ExecutorService;
import java.util.concurrent.Executors;

import io.flutter.embedding.android.FlutterFragmentActivity;
import io.flutter.embedding.engine.FlutterEngine;
import io.flutter.plugin.common.MethodCall;
import io.flutter.plugin.common.MethodChannel;

public class MainActivity extends FlutterFragmentActivity {
    private final ExecutorService reader = Executors.newSingleThreadExecutor();
    private MethodChannel.Result pending;
    private MethodChannel channel;
    private final ActivityResultLauncher<String[]> prompt = registerForActivityResult(
            new ActivityResultContracts.RequestMultiplePermissions(), grants -> finishRequest());

    private String imagePermission() {
        return SDK_INT >= 33 ? READ_MEDIA_IMAGES : READ_EXTERNAL_STORAGE;
    }

    private final PhotoDeletion deletion = new PhotoDeletion(this);

    String access() {
        if (checkSelfPermission(imagePermission()) == PERMISSION_GRANTED) return "full";
        if (SDK_INT >= 34 && checkSelfPermission(READ_MEDIA_VISUAL_USER_SELECTED)
                == PERMISSION_GRANTED) return "limited";
        return "denied";
    }

    private void finishRequest() {
        MethodChannel.Result result = pending;
        pending = null;
        if (result != null) result.success(access());
    }

    @Override
    public void configureFlutterEngine(FlutterEngine engine) {
        super.configureFlutterEngine(engine);
        channel = new MethodChannel(engine.getDartExecutor().getBinaryMessenger(),
                "swipe_cleaner/gallery");
        channel.setMethodCallHandler(this::handle);
    }

    private void handle(MethodCall call, MethodChannel.Result result) {
        switch (call.method) {
            case "preferences":
            case "save":
            case "storage":
                reader.execute(() -> {
                    try {
                        if ("storage".equals(call.method)) {
                            android.os.StatFs stats = new android.os.StatFs(getFilesDir().getPath());
                            result.success(java.util.Arrays.asList(
                                    stats.getTotalBytes(), stats.getAvailableBytes()));
                        } else if ("save".equals(call.method)) {
                            result.success(getSharedPreferences("local", MODE_PRIVATE).edit()
                                    .putString("state", (String) call.arguments).commit());
                        } else {
                            String version = getPackageManager().getPackageInfo(getPackageName(), 0).versionName;
                            result.success(java.util.Arrays.asList(version,
                                    getSharedPreferences("local", MODE_PRIVATE).getString("state", "")));
                        }
                    } catch (Exception error) {
                        result.error("local", "Local data unavailable", null);
                    }
                });
                break;
            case "access":
                result.success(access());
                break;
            case "request":
                if (pending != null) {
                    result.error("busy", "Request in progress", null);
                } else if ("full".equals(access())) {
                    result.success("full");
                } else {
                    pending = result;
                    try {
                        prompt.launch(SDK_INT >= 34
                                ? new String[]{READ_MEDIA_IMAGES, READ_MEDIA_VISUAL_USER_SELECTED}
                                : new String[]{imagePermission()});
                    } catch (RuntimeException error) {
                        pending = null;
                        result.error("request", "Cannot request access", null);
                    }
                }
                break;
            case "move":
                deletion.move(call, result);
                break;
            case "delete":
                deletion.start(call.arguments, result);
                break;
            case "settings":
                startActivity(new Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS,
                        Uri.parse("package:" + getPackageName())));
                result.success(null);
                break;
            case "albums":
            case "counts":
            case "photos":
            case "thumbnail":
                reader.execute(() -> {
                    try {
                        if ("denied".equals(access())) throw new SecurityException();
                        result.success(new GalleryReader(getContentResolver()).read(call));
                    } catch (SecurityException error) {
                        result.error("denied", "Photo access changed", null);
                    } catch (Exception error) {
                        result.error("gallery", "Unable to read gallery", null);
                    }
                });
                break;
            default:
                result.notImplemented();
        }
    }

    @Override
    public void cleanUpFlutterEngine(FlutterEngine engine) {
        channel.setMethodCallHandler(null);
        finishRequest();
        deletion.close();
        reader.shutdownNow();
        super.cleanUpFlutterEngine(engine);
    }
}
