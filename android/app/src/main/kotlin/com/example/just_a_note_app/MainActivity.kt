package com.example.just_a_note_app

import android.annotation.TargetApi
import android.app.Activity
import android.content.ContentUris
import android.content.ContentValues
import android.content.Intent
import android.net.Uri
import android.os.Build
import android.os.Environment
import android.provider.DocumentsContract
import android.provider.MediaStore
import android.provider.OpenableColumns
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.io.File
import java.io.IOException
import java.util.concurrent.Executors

class MainActivity : FlutterActivity() {
    companion object {
        private const val EXPORT_CHANNEL = "com.example.just_a_note_app/note_export"
        private const val REQUEST_CODE_PICK_EXPORT_DIR = 9041
    }

    private val ioExecutor = Executors.newSingleThreadExecutor()
    private var pendingPickResult: MethodChannel.Result? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, EXPORT_CHANNEL)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "pickExportDirectory" -> handlePickExportDirectory(result)
                    "writeTxtFile" -> handleWriteTxtFile(call, result)
                    else -> result.notImplemented()
                }
            }
    }

    override fun onDestroy() {
        ioExecutor.shutdown()
        super.onDestroy()
    }

    private fun handlePickExportDirectory(result: MethodChannel.Result) {
        if (pendingPickResult != null) {
            result.error("PICK_IN_PROGRESS", "Đang mở hộp thoại chọn thư mục.", null)
            return
        }
        pendingPickResult = result
        val intent = Intent(Intent.ACTION_OPEN_DOCUMENT_TREE).apply {
            addFlags(
                Intent.FLAG_GRANT_READ_URI_PERMISSION or
                    Intent.FLAG_GRANT_WRITE_URI_PERMISSION or
                    Intent.FLAG_GRANT_PERSISTABLE_URI_PERMISSION or
                    Intent.FLAG_GRANT_PREFIX_URI_PERMISSION
            )
        }
        try {
            @Suppress("DEPRECATION")
            startActivityForResult(intent, REQUEST_CODE_PICK_EXPORT_DIR)
        } catch (e: Exception) {
            pendingPickResult = null
            result.error("PICK_FAILED", e.message ?: "Không thể mở trình chọn thư mục.", null)
        }
    }

    @Deprecated("Deprecated in Java")
    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        if (requestCode == REQUEST_CODE_PICK_EXPORT_DIR) {
            val callback = pendingPickResult
            pendingPickResult = null
            if (callback == null) return

            if (resultCode != Activity.RESULT_OK || data?.data == null) {
                callback.success(null)
                return
            }

            val treeUri = data.data!!
            val flags = (data.flags and (
                Intent.FLAG_GRANT_READ_URI_PERMISSION or
                    Intent.FLAG_GRANT_WRITE_URI_PERMISSION
                )).takeIf { it != 0 }
                ?: (Intent.FLAG_GRANT_READ_URI_PERMISSION or Intent.FLAG_GRANT_WRITE_URI_PERMISSION)

            try {
                contentResolver.takePersistableUriPermission(treeUri, flags)
            } catch (e: SecurityException) {
                callback.error(
                    "PERMISSION_DENIED",
                    "Không thể lưu quyền ghi lâu dài cho thư mục đã chọn.",
                    e.message
                )
                return
            }

            val label = resolveTreeDisplayLabel(treeUri)
            callback.success(
                mapOf(
                    "uri" to treeUri.toString(),
                    "label" to label
                )
            )
            return
        }
        @Suppress("DEPRECATION")
        super.onActivityResult(requestCode, resultCode, data)
    }

    private fun handleWriteTxtFile(call: MethodCall, result: MethodChannel.Result) {
        val fileName = call.argument<String>("fileName")?.trim()
        val content = call.argument<String>("content")
        val treeUri = call.argument<String>("treeUri")?.trim()
        val conflictStrategy = call.argument<String>("conflictStrategy") ?: "ask"

        if (fileName.isNullOrEmpty() || content == null) {
            result.error("INVALID_ARGS", "Thiếu tên file hoặc nội dung cần xuất.", null)
            return
        }

        ioExecutor.execute {
            try {
                val response = if (!treeUri.isNullOrEmpty()) {
                    writeToSafTree(Uri.parse(treeUri), fileName, content, conflictStrategy)
                } else {
                    writeToDownloads(fileName, content, conflictStrategy)
                }
                runOnUiThread { result.success(response) }
            } catch (e: SecurityException) {
                runOnUiThread {
                    result.error(
                        "PERMISSION_REVOKED",
                        "Không còn quyền ghi vào thư mục đã chọn. Hãy chọn lại trong Cài đặt.",
                        e.message
                    )
                }
            } catch (e: Exception) {
                runOnUiThread {
                    result.error("EXPORT_FAILED", e.message ?: "Không thể xuất file.", null)
                }
            }
        }
    }

    private fun writeToSafTree(
        treeUri: Uri,
        fileName: String,
        content: String,
        conflictStrategy: String
    ): Map<String, String> {
        val treeDocId = DocumentsContract.getTreeDocumentId(treeUri)
        val parentDocUri = DocumentsContract.buildDocumentUriUsingTree(treeUri, treeDocId)
        val childrenUri = DocumentsContract.buildChildDocumentsUriUsingTree(treeUri, treeDocId)

        val existingByLowerName = mutableMapOf<String, Pair<String, String>>()
        contentResolver.query(
            childrenUri,
            arrayOf(
                DocumentsContract.Document.COLUMN_DOCUMENT_ID,
                DocumentsContract.Document.COLUMN_DISPLAY_NAME
            ),
            null,
            null,
            null
        )?.use { cursor ->
            val idIdx = cursor.getColumnIndex(DocumentsContract.Document.COLUMN_DOCUMENT_ID)
            val nameIdx = cursor.getColumnIndex(DocumentsContract.Document.COLUMN_DISPLAY_NAME)
            while (cursor.moveToNext()) {
                val docId = if (idIdx >= 0) cursor.getString(idIdx) else null
                val name = if (nameIdx >= 0) cursor.getString(nameIdx) else null
                if (!docId.isNullOrEmpty() && !name.isNullOrEmpty()) {
                    existingByLowerName[name.lowercase()] = docId to name
                }
            }
        } ?: throw SecurityException("Không thể đọc thư mục đích.")

        val existing = existingByLowerName[fileName.lowercase()]
        if (existing != null) {
            when (conflictStrategy) {
                "ask" -> return mapOf("status" to "exists", "fileName" to existing.second)
                "overwrite" -> {
                    val existingDocUri =
                        DocumentsContract.buildDocumentUriUsingTree(treeUri, existing.first)
                    writeUtf8ToUri(existingDocUri, content)
                    return mapOf("status" to "written", "fileName" to existing.second)
                }
            }
        }

        val targetName = if (existing != null && conflictStrategy == "rename") {
            buildUniqueFileName(fileName, existingByLowerName.keys)
        } else {
            fileName
        }

        val createdUri = DocumentsContract.createDocument(
            contentResolver,
            parentDocUri,
            "text/plain",
            targetName
        ) ?: throw IOException("Không thể tạo file mới trong thư mục đã chọn.")

        try {
            writeUtf8ToUri(createdUri, content)
        } catch (e: Exception) {
            runCatching { DocumentsContract.deleteDocument(contentResolver, createdUri) }
            throw e
        }

        val actualName = queryDisplayName(createdUri) ?: targetName
        return mapOf("status" to "written", "fileName" to actualName)
    }

    private fun writeToDownloads(
        fileName: String,
        content: String,
        conflictStrategy: String
    ): Map<String, String> {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            return writeToMediaStoreDownloads(fileName, content, conflictStrategy)
        }
        return writeToLegacyDownloads(fileName, content, conflictStrategy)
    }

    @TargetApi(Build.VERSION_CODES.Q)
    private fun writeToMediaStoreDownloads(
        fileName: String,
        content: String,
        conflictStrategy: String
    ): Map<String, String> {
        val collection = MediaStore.Downloads.EXTERNAL_CONTENT_URI
        val downloadsRelativePath = "${Environment.DIRECTORY_DOWNLOADS}/"
        val existingByLowerName = mutableMapOf<String, Pair<Long, String>>()

        contentResolver.query(
            collection,
            arrayOf(
                MediaStore.MediaColumns._ID,
                MediaStore.MediaColumns.DISPLAY_NAME
            ),
            "${MediaStore.MediaColumns.RELATIVE_PATH} = ?",
            arrayOf(downloadsRelativePath),
            null
        )?.use { cursor ->
            val idIdx = cursor.getColumnIndex(MediaStore.MediaColumns._ID)
            val nameIdx = cursor.getColumnIndex(MediaStore.MediaColumns.DISPLAY_NAME)
            while (cursor.moveToNext()) {
                if (idIdx < 0 || nameIdx < 0) continue
                val id = cursor.getLong(idIdx)
                val name = cursor.getString(nameIdx) ?: continue
                existingByLowerName[name.lowercase()] = id to name
            }
        }

        val existing = existingByLowerName[fileName.lowercase()]
        if (existing != null) {
            when (conflictStrategy) {
                "ask" -> return mapOf("status" to "exists", "fileName" to existing.second)
                "overwrite" -> {
                    val existingUri = ContentUris.withAppendedId(collection, existing.first)
                    writeUtf8ToUri(existingUri, content)
                    return mapOf("status" to "written", "fileName" to existing.second)
                }
            }
        }

        val targetName = if (existing != null && conflictStrategy == "rename") {
            buildUniqueFileName(fileName, existingByLowerName.keys)
        } else {
            fileName
        }

        val values = ContentValues().apply {
            put(MediaStore.MediaColumns.DISPLAY_NAME, targetName)
            put(MediaStore.MediaColumns.MIME_TYPE, "text/plain")
            put(MediaStore.MediaColumns.RELATIVE_PATH, Environment.DIRECTORY_DOWNLOADS)
            put(MediaStore.MediaColumns.IS_PENDING, 1)
        }

        val itemUri = contentResolver.insert(collection, values)
            ?: throw IOException("Không thể tạo file trong thư mục Downloads.")

        try {
            writeUtf8ToUri(itemUri, content)
            val completed = ContentValues().apply {
                put(MediaStore.MediaColumns.IS_PENDING, 0)
            }
            contentResolver.update(itemUri, completed, null, null)
        } catch (e: Exception) {
            runCatching { contentResolver.delete(itemUri, null, null) }
            throw e
        }

        val actualName = queryDisplayName(itemUri) ?: targetName
        return mapOf("status" to "written", "fileName" to actualName)
    }

    @Suppress("DEPRECATION")
    private fun writeToLegacyDownloads(
        fileName: String,
        content: String,
        conflictStrategy: String
    ): Map<String, String> {
        val downloadsDir =
            Environment.getExternalStoragePublicDirectory(Environment.DIRECTORY_DOWNLOADS)
        if (!downloadsDir.exists() && !downloadsDir.mkdirs()) {
            throw IOException("Không thể truy cập thư mục Downloads.")
        }

        val existingNamesLower = downloadsDir.listFiles()
            ?.map { it.name.lowercase() }
            ?.toSet()
            ?: emptySet()

        val initialFile = File(downloadsDir, fileName)
        if (initialFile.exists() || existingNamesLower.contains(fileName.lowercase())) {
            when (conflictStrategy) {
                "ask" -> return mapOf("status" to "exists", "fileName" to fileName)
                "overwrite" -> {
                    initialFile.writeText(content, Charsets.UTF_8)
                    return mapOf("status" to "written", "fileName" to initialFile.name)
                }
            }
        }

        val targetName = if (conflictStrategy == "rename") {
            buildUniqueFileName(fileName, existingNamesLower)
        } else {
            fileName
        }

        val targetFile = File(downloadsDir, targetName)
        targetFile.writeText(content, Charsets.UTF_8)
        return mapOf("status" to "written", "fileName" to targetFile.name)
    }

    private fun writeUtf8ToUri(uri: Uri, content: String) {
        val output = contentResolver.openOutputStream(uri, "wt")
            ?: throw IOException("Không thể mở luồng ghi file.")
        output.use { stream ->
            stream.write(content.toByteArray(Charsets.UTF_8))
            stream.flush()
        }
    }

    private fun queryDisplayName(uri: Uri): String? {
        return contentResolver.query(
            uri,
            arrayOf(OpenableColumns.DISPLAY_NAME),
            null,
            null,
            null
        )?.use { cursor ->
            val idx = cursor.getColumnIndex(OpenableColumns.DISPLAY_NAME)
            if (cursor.moveToFirst() && idx >= 0) cursor.getString(idx) else null
        }
    }

    private fun resolveTreeDisplayLabel(treeUri: Uri): String {
        val docId = runCatching { DocumentsContract.getTreeDocumentId(treeUri) }.getOrNull()
        if (!docId.isNullOrBlank()) {
            if (docId.startsWith("primary:")) {
                val relative = docId.removePrefix("primary:").trim('/')
                return if (relative.isEmpty()) "Bộ nhớ trong" else relative
            }
            val colonIndex = docId.indexOf(':')
            if (colonIndex >= 0 && colonIndex < docId.length - 1) {
                val relative = docId.substring(colonIndex + 1).trim('/')
                if (relative.isNotEmpty()) return relative
            }
        }
        val parentDocUri = runCatching {
            DocumentsContract.buildDocumentUriUsingTree(
                treeUri,
                DocumentsContract.getTreeDocumentId(treeUri)
            )
        }.getOrNull()
        return parentDocUri?.let { queryDisplayName(it) } ?: "Thư mục đã chọn"
    }

    private fun buildUniqueFileName(fileName: String, existingLowerNames: Set<String>): String {
        val dotIndex = fileName.lastIndexOf('.')
        val base = if (dotIndex > 0) fileName.substring(0, dotIndex) else fileName
        val ext = if (dotIndex > 0) fileName.substring(dotIndex) else ""

        var index = 1
        while (true) {
            val candidate = "$base ($index)$ext"
            if (!existingLowerNames.contains(candidate.lowercase())) {
                return candidate
            }
            index++
        }
    }
}
