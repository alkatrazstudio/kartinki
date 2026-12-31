package net.alkatrazstudio.kartinki

import android.content.ClipData
import android.content.ClipboardManager
import android.graphics.Bitmap
import android.media.MediaMetadataRetriever
import android.os.Bundle
import android.view.WindowManager
import androidx.core.content.FileProvider
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.ByteArrayOutputStream
import java.io.File
import java.util.UUID

class MainActivity: FlutterActivity() {
    companion object {
        private const val CHANNEL = "kartinki.alkatrazstudio.net/channel"
    }

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL).setMethodCallHandler {
            call, result -> try {
                when(call.method) {
                    "fetchFrame" -> {
                        val filename = call.argument<String>("filename") ?: ""
                        val atSecs = call.argument<Double>("atSecs") ?: 0.0
                        val bytes = fetchFrame(filename, atSecs)
                        result.success(bytes)
                    }
                    "copyFileToClipboard" -> {
                        val filename = call.argument<String>("filename") ?: ""
                        copyFileToClipboard(filename)
                        result.success(null)
                    }
                    "setFlagSecure" -> {
                        val isSet = call.argument<Boolean>("isSet") ?: true
                        setFlagSecure(isSet)
                        result.success(null)
                    }
                }
            } catch(e: Exception) {
                result.error("ERROR", e.message ?: "N/A", null)
            }
        }
    }

    fun fetchFrame(filename: String, atSecs: Double): ByteArray? {
        val retriever = MediaMetadataRetriever()
        try {
            retriever.setDataSource(filename)
            val frame = retriever.getFrameAtTime(
                (atSecs * 1_000_000).toLong(),
                MediaMetadataRetriever.OPTION_CLOSEST
            ) ?: return null
            val stream = ByteArrayOutputStream()
            frame.compress(Bitmap.CompressFormat.PNG, 100, stream)
            val byteArray = stream.toByteArray()
            return byteArray
        } finally {
            retriever.release()
        }
    }

    fun copyFileToClipboard(sourcePath: String) {
        // copy the file to the clipboard dir
        val targetDir = File(cacheDir, "root/clipboard")
        targetDir.mkdirs()
        val targetBaseName = UUID.randomUUID().toString()
        val sourceFile = File(sourcePath)
        val sourceExtension = sourceFile.extension
        val targetName = if (sourceExtension.isNotEmpty()) "$targetBaseName.$sourceExtension" else targetBaseName
        val targetFile = File(targetDir, targetName)
        sourceFile.copyTo(targetFile)

        // put the copied file's reference to the clipboard
        val targetUri = FileProvider.getUriForFile(
            this,
            "$packageName.fileprovider",
            targetFile
        )
        val sourceLabel = packageName + "/" + (sourceFile.parentFile?.name ?: "") + "/" + sourceFile.name
        val clip = ClipData.newUri(contentResolver, sourceLabel, targetUri)
        val clipboard = getSystemService(CLIPBOARD_SERVICE) as ClipboardManager
        clipboard.setPrimaryClip(clip)

        // remove any older files in the clipboard dir
        val targetCanonicalPath = targetFile.canonicalPath
        runCatching {
            targetDir.listFiles()
                ?.filter { it.isFile && it.canonicalPath != targetCanonicalPath }
                ?.forEach { runCatching { it.delete() } }
        }
    }

    fun setFlagSecure(isSet: Boolean) {
        if(isSet)
            window.addFlags(WindowManager.LayoutParams.FLAG_SECURE)
        else
            window.clearFlags(WindowManager.LayoutParams.FLAG_SECURE)
    }
}
