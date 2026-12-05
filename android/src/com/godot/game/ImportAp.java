package com.godot.game;

import android.app.Activity;
import android.content.Intent;
import android.os.Bundle;
import java.io.File;
import java.io.FileOutputStream;
import java.io.InputStream;

/** Storage Access Framework bridge. Copies only the user-selected document. */
public final class ImportAp extends GodotApp {
    private static final int REQUEST_ZIP = 19793;
    private static volatile ImportAp current;
    private static volatile String result = "";
    private static volatile boolean pending;

    @Override public void onCreate(Bundle state) {
        super.onCreate(state);
        current = this;
    }

    public static boolean openDocument() {
        final ImportAp activity = current;
        if (activity == null || pending) return false;
        pending = true;
        result = "";
        activity.runOnUiThread(() -> {
            try {
                Intent intent = new Intent(Intent.ACTION_OPEN_DOCUMENT);
                intent.addCategory(Intent.CATEGORY_OPENABLE);
                intent.setType("*/*");
                intent.putExtra(Intent.EXTRA_MIME_TYPES, new String[]{"application/zip", "application/x-zip-compressed", "application/octet-stream"});
                intent.addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION);
                activity.startActivityForResult(intent, REQUEST_ZIP);
            } catch (Exception failure) {
                result = "ERROR:No document picker is available. Install or enable your Android Files app.";
                pending = false;
            }
        });
        return true;
    }

    @Override public void onActivityResult(int requestCode, int resultCode, Intent data) {
        if (requestCode != REQUEST_ZIP) {
            super.onActivityResult(requestCode, resultCode, data);
            return;
        }
        if (resultCode != Activity.RESULT_OK || data == null || data.getData() == null) {
            result = "CANCELLED";
            pending = false;
            return;
        }
        final android.net.Uri uri = data.getData();
        new Thread(() -> {
            File copy = new File(getCacheDir(), "moon-selected-import.zip");
            try (InputStream input = getContentResolver().openInputStream(uri);
                 FileOutputStream output = new FileOutputStream(copy)) {
                if (input == null) throw new java.io.IOException("Unreadable document");
                byte[] buffer = new byte[65536];
                long total = 0;
                int count;
                while ((count = input.read(buffer)) != -1) {
                    total += count;
                    if (total > 67108864) throw new java.io.IOException("ZIP exceeds 64 MiB limit");
                    output.write(buffer, 0, count);
                }
                output.flush();
                result = copy.getAbsolutePath();
            } catch (Exception failure) {
                copy.delete();
                result = "ERROR:Cannot copy the selected ZIP. Check free space and select a locally downloaded file under 64 MiB.";
            } finally {
                pending = false;
            }
        }, "MoonDocumentImport").start();
    }

    public static String getResult() { return pending ? "" : result; }

    public static void clearResult() {
        if (pending) return;
        result = "";
        ImportAp activity = current;
        if (activity != null) new File(activity.getCacheDir(), "moon-selected-import.zip").delete();
    }

    @Override public void onDestroy() {
        if (current == this) current = null;
        super.onDestroy();
    }
}
