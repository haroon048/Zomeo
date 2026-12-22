package com.zomeo.app

import android.app.Activity
import android.content.Intent
import android.net.Uri
import android.provider.OpenableColumns
import io.flutter.embedding.android.FlutterFragmentActivity
import io.flutter.embedding.engine.FlutterEngine
import com.google.firebase.appdistribution.FirebaseAppDistribution
import io.flutter.plugin.common.MethodChannel
import java.io.File
import java.io.FileOutputStream

class MainActivity : FlutterFragmentActivity() {
    private var pendingResult: MethodChannel.Result? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL)
            .setMethodCallHandler { call, result ->
                if (call.method == "pickAudio") {
                    if (pendingResult != null) {
                        result.error("already_active", "The music picker is already open.", null)
                    } else {
                        pendingResult = result
                        val intent = Intent(Intent.ACTION_OPEN_DOCUMENT).apply {
                            addCategory(Intent.CATEGORY_OPENABLE)
                            type = "audio/*"
                            addFlags(
                                Intent.FLAG_GRANT_READ_URI_PERMISSION or
                                    Intent.FLAG_GRANT_PERSISTABLE_URI_PERMISSION
                            )
                        }
                        startActivityForResult(intent, REQUEST_PICK_AUDIO)
                    }
                } else {
                    result.notImplemented()
                }
            }
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, UPDATE_CHANNEL)
            .setMethodCallHandler { call, result ->
                if (call.method == "checkForUpdate") {
                    // Prebuilt App Distribution sign-in/update dialog.
                    // Failures (tester not signed in, Tester API off)
                    // must never block the app.
                    try {
                        FirebaseAppDistribution.getInstance()
                            .updateIfNewReleaseAvailable()
                            .addOnFailureListener { }
                    } catch (_: Exception) {
                    }
                    result.success(null)
                } else {
                    result.notImplemented()
                }
            }
    }

    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        super.onActivityResult(requestCode, resultCode, data)
        if (requestCode != REQUEST_PICK_AUDIO) return
        val result = pendingResult ?: return
        pendingResult = null
        val uri = data?.data
        if (resultCode != Activity.RESULT_OK || uri == null) {
            result.success(null)
            return
        }
        try {
            result.success(copyPickedAudio(uri))
        } catch (error: Exception) {
            result.error("pick_failed", error.message ?: "The music file could not be read.", null)
        }
    }

    private fun copyPickedAudio(uri: Uri): Map<String, Any> {
        var name = "song.mp3"
        var size = -1L
        contentResolver.query(
            uri,
            arrayOf(OpenableColumns.DISPLAY_NAME, OpenableColumns.SIZE),
            null,
            null,
            null
        )?.use { cursor ->
            if (cursor.moveToFirst()) {
                val nameIndex = cursor.getColumnIndex(OpenableColumns.DISPLAY_NAME)
                val sizeIndex = cursor.getColumnIndex(OpenableColumns.SIZE)
                if (nameIndex >= 0 && !cursor.isNull(nameIndex)) {
                    name = cursor.getString(nameIndex).ifBlank { name }
                }
                if (sizeIndex >= 0 && !cursor.isNull(sizeIndex)) {
                    size = cursor.getLong(sizeIndex)
                }
            }
        }
        if (size > MAX_BYTES) {
            throw IllegalArgumentException("This song is larger than 25 MB. Please select a smaller song.")
        }
        val safeName = name.replace(Regex("[^A-Za-z0-9._-]"), "_")
        val target = File(cacheDir, "picked_${System.currentTimeMillis()}_$safeName")
        val input = contentResolver.openInputStream(uri)
            ?: throw IllegalStateException("The selected music file could not be read.")
        input.use { stream ->
            FileOutputStream(target).use { output ->
                val buffer = ByteArray(DEFAULT_BUFFER_SIZE)
                var total = 0L
                while (true) {
                    val read = stream.read(buffer)
                    if (read < 0) break
                    total += read
                    if (total > MAX_BYTES) {
                        target.delete()
                        throw IllegalArgumentException(
                            "This song is larger than 25 MB. Please select a smaller song."
                        )
                    }
                    output.write(buffer, 0, read)
                }
                size = total
            }
        }
        return mapOf("path" to target.absolutePath, "name" to name, "size" to size)
    }

    companion object {
        private const val CHANNEL = "com.zomeo.app/audio_picker"
        private const val UPDATE_CHANNEL = "com.zomeo.app/app_distribution"
        private const val REQUEST_PICK_AUDIO = 7301
        private const val MAX_BYTES = 25L * 1024L * 1024L
    }
}
