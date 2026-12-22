package com.example.swipe_cleaner;

import android.content.ContentResolver;
import android.content.ContentValues;
import android.database.Cursor;
import android.net.Uri;
import android.os.Build;
import android.os.Environment;
import android.provider.MediaStore;
import android.provider.MediaStore.Images.Media;

import java.util.ArrayList;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;

final class PhotoFolders {
    private static final String ROOT = "Pictures/Swipe Cleaner/";
    private final ContentResolver resolver;
    private String path;
    private boolean create;

    PhotoFolders(ContentResolver resolver) {
        this.resolver = resolver;
    }

    private boolean safe(String path) {
        if (path == null || !path.endsWith("/") ||
                !(path.startsWith("Pictures/") || path.startsWith("DCIM/"))) return false;
        for (String part : path.substring(0, path.length() - 1).split("/", -1)) {
            if (part.isEmpty() || part.startsWith(".") || part.endsWith(".")
                    || !part.equals(part.trim()) || part.matches(".*[\\\\:*?\"<>|\\p{Cntrl}].*")
                    || part.contains("\n") || part.contains("\r")) return false;
        }
        return true;
    }

    boolean select(String value, boolean fresh) {
        if (!safe(value)) return false;
        if (fresh && (!value.startsWith(ROOT) || value.length() <= ROOT.length() + 1
                || value.length() > ROOT.length() + 65
                || value.indexOf('/', ROOT.length()) != value.length() - 1)) return false;
        path = value;
        create = fresh;
        return true;
    }

    private boolean mounted() {
        return Environment.MEDIA_MOUNTED.equals(Environment.getExternalStorageState());
    }

    List<Map<String, Object>> albums() {
        if (Build.VERSION.SDK_INT < 30) throw new UnsupportedOperationException();
        Map<String, Map<String, Object>> groups = new LinkedHashMap<>();
        String[] columns = {Media.BUCKET_ID, Media.RELATIVE_PATH, Media.VOLUME_NAME};
        try (Cursor rows = resolver.query(Media.EXTERNAL_CONTENT_URI, columns, null, null,
                Media.RELATIVE_PATH + " ASC")) {
            if (rows == null) throw new IllegalStateException();
            boolean writable = mounted();
            while (rows.moveToNext()) {
                String id = rows.getString(0);
                String location = rows.getString(1);
                if (id == null || location == null) continue;
                Map<String, Object> item = groups.get(id);
                if (item == null) {
                    item = new LinkedHashMap<>();
                    item.put("id", id);
                    item.put("path", location);
                    item.put("writable", writable && safe(location)
                            && MediaStore.VOLUME_EXTERNAL_PRIMARY.equals(rows.getString(2)));
                    item.put("count", 0);
                    groups.put(id, item);
                }
                item.put("count", (int) item.get("count") + 1);
            }
        }
        return new ArrayList<>(groups.values());
    }

    private boolean exists(String name) {
        Uri files = MediaStore.Files.getContentUri(MediaStore.VOLUME_EXTERNAL_PRIMARY);
        String where = Media.RELATIVE_PATH + " = ? COLLATE NOCASE";
        if (name != null) where += " AND " + Media.DISPLAY_NAME + " = ? COLLATE NOCASE";
        try (Cursor rows = resolver.query(files, new String[]{Media._ID}, where,
                name == null ? new String[]{path} : new String[]{path, name}, null)) {
            if (rows == null) throw new IllegalStateException();
            return rows.moveToFirst();
        }
    }

    String check(Uri uri) {
        try {
            return inspect(uri, false);
        } catch (RuntimeException error) {
            return "failed";
        }
    }

    String apply(Uri uri) {
        try {
            // Repeat after consent, including conflicts introduced by earlier moves.
            String issue = inspect(uri, false);
            if (issue != null) return issue;
            ContentValues values = new ContentValues();
            values.put(Media.RELATIVE_PATH, path);
            if (resolver.update(uri, values, null, null) != 1) return "failed";
            return inspect(uri, true);
        } catch (RuntimeException error) {
            return "failed";
        }
    }

    private String inspect(Uri uri, boolean verify) {
        if (!mounted()) return "failed";
        String[] columns = {Media.VOLUME_NAME, Media.RELATIVE_PATH, Media.DISPLAY_NAME};
        try (Cursor row = resolver.query(uri, columns, null, null, null)) {
            if (row == null) return "failed";
            if (!row.moveToFirst()) return verify ? "failed" : "unavailable";
            if (!MediaStore.VOLUME_EXTERNAL_PRIMARY.equals(row.getString(0))) return "unsupported";
            boolean same = path.equalsIgnoreCase(row.getString(1));
            if (verify) return same ? "moved" : "failed";
            if (same) return "already";
            if (!create && !exists(null)) return "failed";
            if (row.isNull(2)) return "failed";
            return exists(row.getString(2)) ? "collision" : null;
        }
    }
}
