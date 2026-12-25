package com.yoshorts.yo_shorts

import android.content.ContentValues
import android.os.Build
import android.os.Environment
import android.provider.MediaStore
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File
import java.io.FileInputStream

class MainActivity : FlutterActivity() {
    private val CHANNEL = "com.yoshorts.app/media"

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL)
            .setMethodCallHandler { call, result ->
                if (call.method == "exportToGallery") {
                    val filePath = call.argument<String>("path")
                    val fileName = call.argument<String>("fileName")
                    val mimeType = call.argument<String>("mimeType") ?: "application/octet-stream"
                    val isVideo = call.argument<Boolean>("isVideo") ?: true

                    if (filePath.isNullOrEmpty() || fileName.isNullOrEmpty()) {
                        result.error("INVALID_ARGS", "Missing file path or name", null)
                        return@setMethodCallHandler
                    }

                    Thread {
                        try {
                            val srcFile = File(filePath)
                            if (!srcFile.exists()) {
                                runOnUiThread {
                                    result.error("NOT_FOUND", "Downloaded file not found", null)
                                }
                                return@Thread
                            }
                            val savedLocation = saveViaMediaStore(srcFile, fileName, mimeType, isVideo)
                            runOnUiThread { result.success(savedLocation) }
                        } catch (e: Exception) {
                            runOnUiThread { result.error("EXPORT_FAILED", e.message, null) }
                        }
                    }.start()
                } else {
                    result.notImplemented()
                }
            }
    }

    private fun saveViaMediaStore(src: File, fileName: String, mimeType: String, isVideo: Boolean): String {
        val resolver = applicationContext.contentResolver
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            val collection = if (isVideo) {
                MediaStore.Video.Media.getContentUri(MediaStore.VOLUME_EXTERNAL_PRIMARY)
            } else {
                MediaStore.Audio.Media.getContentUri(MediaStore.VOLUME_EXTERNAL_PRIMARY)
            }
            val relDir = if (isVideo) {
                "${Environment.DIRECTORY_MOVIES}/YO shorts"
            } else {
                "${Environment.DIRECTORY_MUSIC}/YO shorts"
            }
            val values = ContentValues().apply {
                put(MediaStore.MediaColumns.DISPLAY_NAME, fileName)
                put(MediaStore.MediaColumns.MIME_TYPE, mimeType)
                put(MediaStore.MediaColumns.RELATIVE_PATH, relDir)
                put(MediaStore.MediaColumns.IS_PENDING, 1)
            }
            val uri = resolver.insert(collection, values)
                ?: throw IllegalStateException("Could not create MediaStore entry")
            resolver.openOutputStream(uri)?.use { out ->
                FileInputStream(src).use { input ->
                    input.copyTo(out)
                }
            } ?: throw IllegalStateException("Could not open output stream")

            values.clear()
            values.put(MediaStore.MediaColumns.IS_PENDING, 0)
            resolver.update(uri, values, null, null)
            return relDir
        } else {
            val baseDir = if (isVideo) {
                Environment.getExternalStoragePublicDirectory(Environment.DIRECTORY_MOVIES)
            } else {
                Environment.getExternalStoragePublicDirectory(Environment.DIRECTORY_MUSIC)
            }
            val outDir = File(baseDir, "YO shorts")
            if (!outDir.exists()) outDir.mkdirs()
            val dst = File(outDir, fileName)
            src.copyTo(dst, overwrite = true)
            return dst.absolutePath
        }
    }
}
