package com.alok.music.data.repository

import android.content.Context
import android.media.MediaMetadataRetriever
import android.net.Uri
import androidx.documentfile.provider.DocumentFile
import com.alok.music.data.model.Song
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.withContext

class LocalMusicRepository(private val context: Context) {

    suspend fun scanFolder(treeUri: Uri): List<Song> = withContext(Dispatchers.IO) {
        val songs = mutableListOf<Song>()
        val root = DocumentFile.fromTreeUri(context, treeUri) ?: return@withContext emptyList()
        
        traverseDirectory(root, songs)
        return@withContext songs
    }

    private fun traverseDirectory(dir: DocumentFile, songs: MutableList<Song>) {
        val files = dir.listFiles()
        for (file in files) {
            if (file.isDirectory) {
                traverseDirectory(file, songs)
            } else {
                val mimeType = file.type ?: ""
                val name = file.name ?: ""
                if (mimeType.contains("audio/") || name.endsWith(".mp3") || name.endsWith(".wav")) {
                    val metadata = extractMetadata(file.uri, name)
                    songs.add(metadata)
                }
            }
        }
    }

    private fun extractMetadata(uri: Uri, fileName: String): Song {
        val retriever = MediaMetadataRetriever()
        var title = fileName.substringBeforeLast(".")
        var artist = "Unknown Artist"
        var duration = 0L

        try {
            retriever.setDataSource(context, uri)
            retriever.extractMetadata(MediaMetadataRetriever.METADATA_KEY_TITLE)?.let { title = it }
            retriever.extractMetadata(MediaMetadataRetriever.METADATA_KEY_ARTIST)?.let { artist = it }
            retriever.extractMetadata(MediaMetadataRetriever.METADATA_KEY_DURATION)?.let { duration = it.toLong() }
        } catch (e: Exception) {
            e.printStackTrace()
        } finally {
            try { retriever.release() } catch (e: Exception) {}
        }

        return Song(
            id = uri.toString(),
            title = title,
            artist = artist,
            path = uri.toString(),
            duration = duration,
            isLocal = true
        )
    }
}
