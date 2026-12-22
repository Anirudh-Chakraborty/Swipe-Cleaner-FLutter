package com.example.swipe_cleaner;

import android.content.ContentResolver;
import android.content.ContentUris;
import android.database.Cursor;
import android.graphics.Bitmap;
import android.os.Build;
import android.os.Bundle;
import android.provider.MediaStore.Images.Media;
import android.provider.MediaStore.Images.Thumbnails;
import android.util.Size;

import java.io.ByteArrayOutputStream;
import java.io.IOException;
import java.util.ArrayList;
import java.util.HashMap;
import java.util.HashSet;
import java.util.List;
import java.util.Map;

import io.flutter.plugin.common.MethodCall;

final class GalleryReader {
    private static final int PAGE_SIZE = 60;
    private final ContentResolver resolver;

    GalleryReader(ContentResolver resolver) {
        this.resolver = resolver;
    }

    Object read(MethodCall call) throws IOException {
        if ("albums".equals(call.method)) return new PhotoFolders(resolver).albums();
        if ("counts".equals(call.method)) return counts();
        if ("photos".equals(call.method) && call.arguments == null) return photos(null);
        long id = ((Number) call.arguments).longValue();
        if (id < 0) throw new IllegalArgumentException();
        if ("photos".equals(call.method)) return photos(id);
        return thumbnail(id);
    }

    // Stream only bucket metadata. Retain one ID per distinct album.
    private Map<String, Integer> counts() throws IOException {
        String[] columns = {Media.BUCKET_ID, Media.BUCKET_DISPLAY_NAME};
        try (Cursor rows = resolver.query(Media.EXTERNAL_CONTENT_URI, columns, null, null, null)) {
            if (rows == null) throw new IOException();
            HashSet<String> albums = new HashSet<>();
            int camera = 0;
            int screenshots = 0;
            while (rows.moveToNext()) {
                if (Thread.currentThread().isInterrupted()) throw new IOException();
                if (!rows.isNull(0)) albums.add(rows.getString(0));
                String name = rows.getString(1);
                if ("Camera".equalsIgnoreCase(name)) camera++;
                if ("Screenshots".equalsIgnoreCase(name)) screenshots++;
            }
            Map<String, Integer> result = new HashMap<>();
            result.put("photos", rows.getCount());
            result.put("albums", albums.size());
            result.put("camera", camera);
            result.put("screenshots", screenshots);
            return result;
        }
    }

    private Cursor queryPage(Long before) {
        String[] columns = {Media._ID, Media.WIDTH, Media.HEIGHT,
                Media.BUCKET_ID, Media.BUCKET_DISPLAY_NAME, Media.SIZE};
        String where = before == null ? null : Media._ID + " < ?";
        String[] args = before == null ? null : new String[]{before.toString()};
        String order = Media._ID + " DESC";
        if (Build.VERSION.SDK_INT < 26) {
            return resolver.query(Media.EXTERNAL_CONTENT_URI, columns, where, args, order);
        }
        Bundle query = new Bundle();
        query.putString(ContentResolver.QUERY_ARG_SQL_SELECTION, where);
        query.putStringArray(ContentResolver.QUERY_ARG_SQL_SELECTION_ARGS, args);
        query.putString(ContentResolver.QUERY_ARG_SQL_SORT_ORDER, order);
        query.putInt(ContentResolver.QUERY_ARG_LIMIT, PAGE_SIZE);
        return resolver.query(Media.EXTERNAL_CONTENT_URI, columns, query, null);
    }

    private List<Map<String, Object>> photos(Long before) throws IOException {
        List<Map<String, Object>> page = new ArrayList<>();
        try (Cursor rows = queryPage(before)) {
            if (rows == null) throw new IOException();
            while (page.size() < PAGE_SIZE && rows.moveToNext()) {
                Map<String, Object> photo = new HashMap<>();
                photo.put("id", rows.getLong(0));
                photo.put("width", rows.getInt(1));
                photo.put("height", rows.getInt(2));
                photo.put("albumId", rows.getString(3));
                photo.put("album", rows.getString(4));
                photo.put("bytes", rows.getLong(5));
                page.add(photo);
            }
        }
        return page;
    }

    @SuppressWarnings("deprecation")
    private byte[] thumbnail(long id) throws IOException {
        Bitmap image = Build.VERSION.SDK_INT >= 29
                ? resolver.loadThumbnail(ContentUris.withAppendedId(Media.EXTERNAL_CONTENT_URI, id),
                        new Size(320, 320), null)
                : Thumbnails.getThumbnail(resolver, id, Thumbnails.MINI_KIND, null);
        if (image == null) return null;
        try {
            ByteArrayOutputStream bytes = new ByteArrayOutputStream();
            if (!image.compress(Bitmap.CompressFormat.JPEG, 85, bytes)) return null;
            return bytes.toByteArray();
        } finally {
            image.recycle();
        }
    }
}
