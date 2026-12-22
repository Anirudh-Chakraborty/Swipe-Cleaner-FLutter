package com.example.swipe_cleaner;

import static android.Manifest.permission.WRITE_EXTERNAL_STORAGE;
import static android.content.pm.PackageManager.PERMISSION_GRANTED;
import static android.os.Build.VERSION.SDK_INT;

import android.app.Activity;
import android.app.RecoverableSecurityException;
import android.content.ContentUris;
import android.content.IntentSender;
import android.database.Cursor;
import android.net.Uri;
import android.provider.MediaStore;
import android.provider.MediaStore.Images.Media;

import androidx.activity.result.ActivityResultLauncher;
import androidx.activity.result.IntentSenderRequest;
import androidx.activity.result.contract.ActivityResultContracts;

import java.util.ArrayList;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;
import java.util.concurrent.ExecutorService;
import java.util.concurrent.Executors;

import io.flutter.plugin.common.MethodChannel;

// One operation per engine. A restored launcher result without its original
// in-memory selection must never authorize a new write.
final class PhotoDeletion {
    private final MainActivity activity;
    private final ExecutorService worker = Executors.newSingleThreadExecutor();
    private final ActivityResultLauncher<String> permission;
    private final ActivityResultLauncher<IntentSenderRequest> consent;
    private final Map<Long, String> outcomes = new LinkedHashMap<>();
    private final List<Long> ids = new ArrayList<>();
    private final List<Uri> batch = new ArrayList<>();
    private MethodChannel.Result pending;
    private volatile boolean closed;
    private int cursor;
    private boolean waiting;
    private PhotoFolders folder;

    void move(io.flutter.plugin.common.MethodCall call, MethodChannel.Result result) {
        if (pending != null || SDK_INT < 30) {
            result.error("move", "Moving requires Android 11 and an idle session", null);
            return;
        }
        PhotoFolders target = new PhotoFolders(activity.getContentResolver());
        if (!target.select(call.argument("path"), Boolean.TRUE.equals(call.argument("create")))) {
            result.error("folder", "Invalid destination", null);
            return;
        }
        begin(call.argument("ids"), result, target);
    }

    PhotoDeletion(MainActivity activity) {
        this.activity = activity;
        permission = activity.registerForActivityResult(
                new ActivityResultContracts.RequestPermission(), allowed -> {
                    if (!waiting || pending == null) return;
                    waiting = false;
                    if (allowed) run(this::advance);
                    else finish("cancelled");
                });
        consent = activity.registerForActivityResult(
                new ActivityResultContracts.StartIntentSenderForResult(), result -> {
                    if (!waiting || pending == null) return;
                    waiting = false;
                    if (result.getResultCode() != Activity.RESULT_OK) {
                        finish("cancelled");
                    } else {
                        run(() -> {
                            if (folder != null) {
                                for (Uri uri : batch) {
                                    if (closed) return;
                                    outcomes.put(ContentUris.parseId(uri), folder.apply(uri));
                                }
                            } else if (SDK_INT == 29) deleteOne(batch.get(0), false);
                            else for (Uri uri : batch) verify(uri);
                            advance();
                        });
                    }
                });
    }

    void start(Object input, MethodChannel.Result result) {
        begin(input, result, null);
    }

    private void begin(Object input, MethodChannel.Result result, PhotoFolders target) {
        if (pending != null || closed || !(input instanceof List)) {
            result.error("delete", "Cannot start deletion", null);
            return;
        }
        folder = target;
        outcomes.clear();
        ids.clear();
        cursor = 0;
        for (Object value : (List<?>) input) {
            if (!(value instanceof Long || value instanceof Integer)
                    || ((Number) value).longValue() <= 0) {
                result.error("invalid", "Invalid photo", null);
                return;
            }
            outcomes.put(((Number) value).longValue(), "pending");
        }
        ids.addAll(outcomes.keySet());
        pending = result;
        if (ids.isEmpty()) finish("failed");
        else if (SDK_INT < 29 && activity.checkSelfPermission(WRITE_EXTERNAL_STORAGE)
                != PERMISSION_GRANTED) {
            waiting = true;
            try {
                permission.launch(WRITE_EXTERNAL_STORAGE);
            } catch (RuntimeException error) {
                finish("failed");
            }
        } else run(this::advance);
    }

    private void run(Runnable action) {
        worker.execute(() -> {
            try {
                action.run();
            } catch (RuntimeException error) {
                activity.runOnUiThread(() -> finish("failed"));
            }
        });
    }

    private boolean present(Uri uri) {
        if (closed || activity.access().equals("denied")) throw new SecurityException();
        try (Cursor rows = activity.getContentResolver().query(uri,
                new String[]{Media._ID}, null, null, null)) {
            if (rows == null) throw new IllegalStateException();
            if (rows.moveToFirst()) return true;
            // Limited access can hide a row without deleting it.
            if (!activity.access().equals("full")) throw new SecurityException();
            return false;
        }
    }

    private void advance() {
        batch.clear();
        while (!closed && cursor < ids.size() && batch.size() < 200) {
            long id = ids.get(cursor++);
            Uri uri = ContentUris.withAppendedId(Media.EXTERNAL_CONTENT_URI, id);
            boolean available;
            try {
                available = present(uri);
            } catch (RuntimeException error) {
                if ("denied".equals(activity.access())) throw error;
                outcomes.put(id, "failed");
                continue;
            }
            if (!available) outcomes.put(id, "unavailable");
            else if (folder != null) {
                String problem = folder.check(uri);
                if (problem == null) batch.add(uri);
                else outcomes.put(id, problem);
            } else if (SDK_INT >= 30) batch.add(uri);
            else if (!deleteOne(uri, true)) return;
        }
        if (closed) return;
        if (SDK_INT >= 30 && !batch.isEmpty()) {
            if (folder != null) {
                ask(MediaStore.createWriteRequest(activity.getContentResolver(), batch)
                        .getIntentSender());
            } else ask(MediaStore.createDeleteRequest(activity.getContentResolver(), batch)
                    .getIntentSender());
        } else activity.runOnUiThread(() -> finish("failed"));
    }

    private boolean deleteOne(Uri uri, boolean canAsk) {
        if (closed) throw new IllegalStateException();
        try {
            int count = activity.getContentResolver().delete(uri, null, null);
            if (count == 1) verify(uri);
            else outcomes.put(ContentUris.parseId(uri), "failed");
        } catch (SecurityException error) {
            if (SDK_INT == 29 && canAsk && error instanceof RecoverableSecurityException) {
                batch.add(uri);
                ask(((RecoverableSecurityException) error).getUserAction()
                        .getActionIntent().getIntentSender());
                return false;
            }
            throw error;
        }
        return true;
    }

    private void verify(Uri uri) {
        long id = ContentUris.parseId(uri);
        try {
            outcomes.put(id, present(uri) ? "failed" : "deleted");
        } catch (RuntimeException error) {
            outcomes.put(id, "failed");
        }
    }

    private void ask(IntentSender sender) {
        activity.runOnUiThread(() -> {
            if (closed) return;
            if (!activity.getLifecycle().getCurrentState()
                    .isAtLeast(androidx.lifecycle.Lifecycle.State.STARTED)) {
                finish("cancelled");
                return;
            }
            try {
                waiting = true;
                consent.launch(new IntentSenderRequest.Builder(sender).build());
            } catch (RuntimeException error) {
                finish("failed");
            }
        });
    }

    private void finish(String unresolved) {
        if (pending == null) return;
        waiting = false;
        for (Map.Entry<Long, String> item : outcomes.entrySet()) {
            if ("pending".equals(item.getValue())) item.setValue(unresolved);
        }
        MethodChannel.Result result = pending;
        pending = null;
        result.success(new LinkedHashMap<>(outcomes));
    }

    void close() {
        closed = true;
        worker.shutdownNow();
        if (pending != null) pending.error("interrupted", "Session ended", null);
        pending = null;
    }
}
