package com.example.mobile_bk

import android.content.ContentValues
import android.content.Intent
import android.content.pm.PackageManager
import android.os.Build
import android.os.Environment
import android.provider.MediaStore
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File
import java.io.FileOutputStream

class MainActivity : FlutterActivity() {
    private val BADGE_CHANNEL = "com.example.mobile_bk/badge"
    private val FILE_CHANNEL = "com.example.mobile_bk/file"

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, BADGE_CHANNEL)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "updateBadge" -> {
                        val count = call.argument<Int>("count") ?: 0
                        updateBadgeCount(count)
                        result.success(true)
                    }
                    "removeBadge" -> {
                        updateBadgeCount(0)
                        result.success(true)
                    }
                    else -> result.notImplemented()
                }
            }

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, FILE_CHANNEL)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "saveToDownloads" -> {
                        val fileName = call.argument<String>("fileName") ?: "file"
                        val fileBytes = call.argument<ByteArray>("fileBytes")
                        val mimeType = call.argument<String>("mimeType") 
                            ?: "application/vnd.openxmlformats-officedocument.spreadsheetml.sheet"
                        if (fileBytes == null) {
                            result.error("INVALID_ARGS", "fileBytes is required", null)
                            return@setMethodCallHandler
                        }
                        try {
                            val savedPath = saveFileToDownloads(fileName, fileBytes, mimeType)
                            result.success(savedPath)
                        } catch (e: Exception) {
                            result.error("SAVE_ERROR", e.message, null)
                        }
                    }
                    else -> result.notImplemented()
                }
            }
    }

    private fun saveFileToDownloads(fileName: String, fileBytes: ByteArray, mimeType: String): String {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            // Android 10+ : Use MediaStore
            val contentValues = ContentValues().apply {
                put(MediaStore.Downloads.DISPLAY_NAME, fileName)
                put(MediaStore.Downloads.MIME_TYPE, mimeType)
                put(MediaStore.Downloads.RELATIVE_PATH, Environment.DIRECTORY_DOWNLOADS)
            }
            val resolver = contentResolver
            val uri = resolver.insert(MediaStore.Downloads.EXTERNAL_CONTENT_URI, contentValues)
                ?: throw Exception("Gagal membuat file di Downloads")
            resolver.openOutputStream(uri)?.use { outputStream ->
                outputStream.write(fileBytes)
                outputStream.flush()
            } ?: throw Exception("Gagal menulis file")
            return "${Environment.DIRECTORY_DOWNLOADS}/$fileName"
        } else {
            // Android 9 and below : Direct file write
            val downloadsDir = Environment.getExternalStoragePublicDirectory(Environment.DIRECTORY_DOWNLOADS)
            if (!downloadsDir.exists()) downloadsDir.mkdirs()
            val file = File(downloadsDir, fileName)
            FileOutputStream(file).use { fos ->
                fos.write(fileBytes)
                fos.flush()
            }
            return file.absolutePath
        }
    }

    private fun updateBadgeCount(count: Int) {
        try {
            // Samsung launcher
            val launcherIntent = Intent("android.intent.action.BADGE_COUNT_UPDATE")
            launcherIntent.putExtra("badge_count", count)
            launcherIntent.putExtra("badge_count_package_name", packageName)
            launcherIntent.putExtra("badge_count_class_name", getLauncherClassName())
            sendBroadcast(launcherIntent)
        } catch (e: Exception) {
            // Ignore if not supported
        }

        try {
            // Huawei launcher
            val bundles = android.os.Bundle()
            bundles.putString("package", packageName)
            bundles.putString("class", getLauncherClassName())
            bundles.putInt("badgenumber", count)
            contentResolver.call(
                android.net.Uri.parse("content://com.huawei.android.launcher.settings/badge/"),
                "change_badge",
                null,
                bundles
            )
        } catch (e: Exception) {
            // Ignore if not supported
        }

        try {
            // Sony launcher
            val launcherIntent = Intent("com.sonyericsson.home.action.UPDATE_BADGE")
            launcherIntent.putExtra("com.sonyericsson.home.intent.extra.badge.ACTIVITY_NAME", getLauncherClassName())
            launcherIntent.putExtra("com.sonyericsson.home.intent.extra.badge.SHOW_MESSAGE", count > 0)
            launcherIntent.putExtra("com.sonyericsson.home.intent.extra.badge.MESSAGE", count.toString())
            launcherIntent.putExtra("com.sonyericsson.home.intent.extra.badge.PACKAGE_NAME", packageName)
            sendBroadcast(launcherIntent)
        } catch (e: Exception) {
            // Ignore if not supported
        }

        try {
            // OPPO/ColorOS launcher
            val bundles = android.os.Bundle()
            bundles.putInt("app_badge_count", count)
            contentResolver.call(
                android.net.Uri.parse("content://com.coloros.badge/badge"),
                "setAppBadgeCount",
                null,
                bundles
            )
        } catch (e: Exception) {
            // Ignore if not supported
        }
    }

    private fun getLauncherClassName(): String {
        val intent = Intent(Intent.ACTION_MAIN)
        intent.addCategory(Intent.CATEGORY_LAUNCHER)
        intent.setPackage(packageName)
        val resolveInfoList = packageManager.queryIntentActivities(intent, PackageManager.MATCH_DEFAULT_ONLY)
        if (resolveInfoList.isNotEmpty()) {
            return resolveInfoList[0].activityInfo.name
        }
        return ""
    }
}