package net.alkatrazstudio.kartinki

import android.content.res.AssetFileDescriptor
import android.database.Cursor
import android.database.MatrixCursor
import android.graphics.Bitmap
import android.graphics.Point
import android.media.ThumbnailUtils
import android.os.CancellationSignal
import android.os.ParcelFileDescriptor
import android.provider.DocumentsContract.Document
import android.provider.DocumentsContract.Root
import android.provider.DocumentsProvider
import android.util.Size
import android.webkit.MimeTypeMap
import io.flutter.util.PathUtils
import java.io.File
import java.io.FileOutputStream

class KartinkiDocumentsProvider : DocumentsProvider() {
    companion object {
        private val DEFAULT_ROOT_PROJECTION = arrayOf(
            Root.COLUMN_ROOT_ID,
            Root.COLUMN_FLAGS,
            Root.COLUMN_ICON,
            Root.COLUMN_TITLE,
            Root.COLUMN_DOCUMENT_ID,
        )
        private val DEFAULT_DOCUMENT_PROJECTION = arrayOf(
            Document.COLUMN_DOCUMENT_ID,
            Document.COLUMN_MIME_TYPE,
            Document.COLUMN_DISPLAY_NAME,
            Document.COLUMN_LAST_MODIFIED,
            Document.COLUMN_SIZE,
            Document.COLUMN_FLAGS,
        )
    }

    private val baseDir: File get() = File(File(PathUtils.getDataDirectory(context!!)).canonicalPath + "/root/folders")
    private val rootDirName: String get() = context!!.applicationInfo.loadLabel(context!!.packageManager).toString()

    private fun getDocIdForFile(file: File): String {
        if (file.canonicalPath == baseDir.canonicalPath) return "/"
        return "/" + File(file.canonicalPath).relativeTo(baseDir).path
    }

    private fun getFileForDocId(docIdOrNull: String?): File {
        val docId = docIdOrNull ?: ""
        require(docId.isNotEmpty()) { "Empty document path" }
        if(docId == "/")
            return baseDir
        val target = File(baseDir, docId.substring(1)).canonicalFile
        require(target.path.startsWith(baseDir.canonicalPath)) { "Invalid documentId" }
        return target
    }

    private fun getMimeType(file: File): String {
        if(file.isDirectory)
            return Document.MIME_TYPE_DIR
        val extension = file.extension.lowercase()
        return MimeTypeMap.getSingleton().getMimeTypeFromExtension(extension)
            ?: "application/octet-stream"
    }

    private fun includeFile(result: MatrixCursor, file: File) {
        if(file.isFile && file.extension != "png" && file.extension != "mp4")
            return
        val docId = getDocIdForFile(file)
        val mimeType = getMimeType(file)

        result.newRow().apply {
            add(Document.COLUMN_DOCUMENT_ID, docId)
            add(Document.COLUMN_DISPLAY_NAME, file.name)
            add(Document.COLUMN_MIME_TYPE, mimeType)
            add(Document.COLUMN_LAST_MODIFIED, file.lastModified())
            add(Document.COLUMN_SIZE, if (file.isDirectory) null else file.length())
            add(Document.COLUMN_FLAGS, if (file.isDirectory) 0 else Document.FLAG_SUPPORTS_THUMBNAIL) // Read-only
        }
    }

    override fun openDocument(
        documentId: String?,
        mode: String?,
        signal: CancellationSignal?,
    ): ParcelFileDescriptor? {
        if(mode != "r")
            throw SecurityException("Provider is read-only; mode '$mode' is not allowed")
        val file = getFileForDocId(documentId)
        return ParcelFileDescriptor.open(file, ParcelFileDescriptor.MODE_READ_ONLY)
    }

    override fun queryChildDocuments(
        parentDocumentId: String?,
        projection: Array<out String?>?,
        sortOrder: String?
    ): Cursor {
        val result = MatrixCursor(projection ?: DEFAULT_DOCUMENT_PROJECTION)
        val parentDir = getFileForDocId(parentDocumentId)
        val isInBaseDir = parentDir.canonicalPath == baseDir.canonicalPath
        parentDir.listFiles()?.forEach { file ->
            if(isInBaseDir || file.isFile)
                includeFile(result, file)
        }
        return result
    }

    override fun queryDocument(
        documentId: String?,
        projection: Array<out String?>?
    ): Cursor {
        val result = MatrixCursor(projection ?: DEFAULT_DOCUMENT_PROJECTION)
        val file = getFileForDocId(documentId)
        includeFile(result, file)
        return result
    }

    override fun queryRoots(projection: Array<out String?>?): Cursor {
        val result = MatrixCursor(projection ?: DEFAULT_ROOT_PROJECTION)
        result.newRow().apply {
            add(Root.COLUMN_ROOT_ID, "/")
            add(Root.COLUMN_DOCUMENT_ID, "/")
            add(Root.COLUMN_TITLE, rootDirName)
            add(Root.COLUMN_ICON, R.mipmap.ic_launcher)
            add(Root.COLUMN_FLAGS, Root.FLAG_SUPPORTS_IS_CHILD)
        }
        return result
    }

    override fun onCreate(): Boolean {
        baseDir.mkdirs()
        return true
    }

    override fun openDocumentThumbnail(
        documentId: String,
        sizeHint: Point,
        signal: CancellationSignal,
    ): AssetFileDescriptor {
        val file = getFileForDocId(documentId)
        val previewFile = File("${file.parent}/preview/${file.nameWithoutExtension}.webp")
        val pfd = ParcelFileDescriptor.open(previewFile, ParcelFileDescriptor.MODE_READ_ONLY)
        return AssetFileDescriptor(pfd, 0, AssetFileDescriptor.UNKNOWN_LENGTH)
    }
}
