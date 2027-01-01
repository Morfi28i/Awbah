package app.sakina.app

import android.content.ContentResolver
import android.content.Context
import android.content.Intent
import android.net.Uri
import android.provider.DocumentsContract
import android.provider.DocumentsContract.Document
import java.io.File
import java.io.FileNotFoundException

/**
 * T-103: the weekly backup file, in the one folder the user picked with Android's own picker. AWBAH asks for no storage
 * permission and sees nothing outside that folder; inside it, it only ever touches the names it writes itself.
 */
object AutoBackup {
    private val OURS = Regex("^AWBAH-Auto-\\d{4}-\\d{2}-\\d{2}\\.json$")
    private val PART = Regex("^AWBAH-Auto-\\d{4}-\\d{2}-\\d{2}\\.json\\.part$")
    private const val RW = Intent.FLAG_GRANT_READ_URI_PERMISSION or Intent.FLAG_GRANT_WRITE_URI_PERMISSION

    fun picker(): Intent = Intent(Intent.ACTION_OPEN_DOCUMENT_TREE)
        .addFlags(RW or Intent.FLAG_GRANT_PERSISTABLE_URI_PERMISSION)

    /** Keeps the picked folder open to AWBAH across restarts, and lets go of the one before it. */
    fun take(ctx: Context, tree: Uri, old: String): Map<String, String> {
        val r = ctx.contentResolver
        r.takePersistableUriPermission(tree, RW)
        if (old.isNotEmpty() && old != tree.toString()) {
            try { r.releasePersistableUriPermission(Uri.parse(old), RW) } catch (_: Exception) {}
        }
        val name = r.query(dir(tree), arrayOf(Document.COLUMN_DISPLAY_NAME), null, null, null)?.use {
            if (it.moveToFirst()) it.getString(0) else null
        }
        return mapOf("uri" to tree.toString(), "name" to (name ?: tree.lastPathSegment ?: ""))
    }

    private fun dir(tree: Uri) = DocumentsContract.buildDocumentUriUsingTree(tree, DocumentsContract.getTreeDocumentId(tree))

    private fun list(r: ContentResolver, tree: Uri): List<Pair<String, Uri>> {
        val kids = DocumentsContract.buildChildDocumentsUriUsingTree(tree, DocumentsContract.getTreeDocumentId(tree))
        val out = mutableListOf<Pair<String, Uri>>()
        val c = r.query(kids, arrayOf(Document.COLUMN_DOCUMENT_ID, Document.COLUMN_DISPLAY_NAME), null, null, null)
            ?: throw FileNotFoundException("folder")
        c.use {
            while (it.moveToNext()) {
                val name = it.getString(1) ?: continue
                out += name to DocumentsContract.buildDocumentUriUsingTree(tree, it.getString(0))
            }
        }
        return out
    }

    /** «ok», «lost» (the folder is gone or closed to AWBAH) or «failed» (no room, for one). */
    fun write(ctx: Context, uri: String, src: File, name: String, keep: Int, unchanged: Boolean): String {
        if (!OURS.matches(name) || keep < 1) return "failed"
        val r = ctx.contentResolver
        val tree = Uri.parse(uri)
        if (r.persistedUriPermissions.none { it.uri == tree && it.isWritePermission && it.isReadPermission }) return "lost"
        val before = try { list(r, tree) } catch (_: Exception) { return "lost" }
        if (unchanged && before.any { OURS.matches(it.first) }) return "ok"
        before.filter { PART.matches(it.first) }.forEach { remove(r, it.second) }   // a write that was cut short

        // written beside today's file and then put in its place, so a copy is never half a file
        var part: Uri? = null
        try {
            part = DocumentsContract.createDocument(r, dir(tree), "application/octet-stream", "$name.part") ?: return "failed"
            copy(r, src, part)
            before.filter { it.first == name }.forEach { remove(r, it.second) }
            try {
                DocumentsContract.renameDocument(r, part, name)
            } catch (_: Exception) {   // some folders (a card, an app's own) can't rename: write it under its name
                val file = DocumentsContract.createDocument(r, dir(tree), "application/json", name) ?: throw FileNotFoundException(name)
                try { copy(r, src, file) } catch (e: Exception) { remove(r, file); throw e }
                remove(r, part)
            }
        } catch (e: Exception) {
            part?.let { remove(r, it) }
            return "failed"
        }
        val now = try { list(r, tree) } catch (_: Exception) { return "ok" }
        if (now.none { it.first == name }) return "failed"
        now.filter { OURS.matches(it.first) }.sortedByDescending { it.first }.drop(keep).forEach { remove(r, it.second) }
        return "ok"
    }

    private fun copy(r: ContentResolver, src: File, to: Uri) {
        val out = r.openOutputStream(to, "w") ?: throw FileNotFoundException("file")
        val sent = out.use { o -> src.inputStream().use { it.copyTo(o) } }
        if (sent != src.length()) throw java.io.IOException("short write")
    }

    private fun remove(r: ContentResolver, doc: Uri) {
        try { DocumentsContract.deleteDocument(r, doc) } catch (_: Exception) {}
    }
}
