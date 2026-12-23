package br.com.photomatch.photo_match

import android.Manifest
import android.os.Build
import android.provider.MediaStore
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.util.concurrent.Executors

class MainActivity : FlutterActivity() {
    private val worker = Executors.newSingleThreadExecutor()

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "photo_match/local")
            .setMethodCallHandler { call, reply ->
                when (call.method) {
                    "directory" -> reply.success(noBackupFilesDir.absolutePath)
                    "canAskAgain" -> {
                        val permission = if (Build.VERSION.SDK_INT >= 33)
                            Manifest.permission.READ_MEDIA_IMAGES
                        else Manifest.permission.READ_EXTERNAL_STORAGE
                        reply.success(shouldShowRequestPermissionRationale(permission))
                    }
                    "visible" -> {
                        val ids = call.arguments<List<String>>() ?: emptyList()
                        worker.execute {
                            try {
                                val visible = visibleImages(ids)
                                runOnUiThread { reply.success(visible) }
                            } catch (error: Exception) {
                                runOnUiThread { reply.error("gallery", error.message, null) }
                            }
                        }
                    }
                    else -> reply.notImplemented()
                }
            }
    }

    // MediaStore excludes the system trash from a normal collection query.
    private fun visibleImages(ids: List<String>): List<String> {
        val found = mutableListOf<String>()
        val key = MediaStore.Images.Media._ID
        for (batch in ids.chunked(400)) {
            val marks = batch.joinToString(",") { "?" }
            val cursor = checkNotNull(contentResolver.query(
                MediaStore.Images.Media.EXTERNAL_CONTENT_URI,
                arrayOf(key), "$key IN ($marks)", batch.toTypedArray(), null
            ))
            cursor.use {
                while (it.moveToNext()) found.add(it.getString(0))
            }
        }
        return found
    }

    override fun onDestroy() {
        worker.shutdown()
        super.onDestroy()
    }
}
