$base_dir = "d:\downloads\music player by ak"

function Write-File {
    param([string]$path, [string]$content)
    $fullPath = Join-Path $base_dir $path
    $dir = Split-Path $fullPath
    if (-not (Test-Path $dir)) {
        New-Item -ItemType Directory -Force -Path $dir | Out-Null
    }
    Set-Content -Path $fullPath -Value $content -Encoding UTF8
}

Write-File "app/src/main/java/com/alok/music/data/model/Song.kt" @"
package com.alok.music.data.model

data class Song(
    val id: String,
    val title: String,
    val artist: String = "Unknown Artist",
    val path: String,
    val duration: Long = 0L,
    val albumArtUri: String? = null,
    val isLocal: Boolean = true
)
"@

Write-File "app/src/main/java/com/alok/music/player/MusicPlaybackService.kt" @"
package com.alok.music.player

import android.app.PendingIntent
import android.content.Intent
import androidx.media3.common.AudioAttributes
import androidx.media3.common.C
import androidx.media3.common.Player
import androidx.media3.exoplayer.ExoPlayer
import androidx.media3.session.MediaSession
import androidx.media3.session.MediaSessionService

class MusicPlaybackService : MediaSessionService() {

    private var mediaSession: MediaSession? = null
    private lateinit var exoPlayer: ExoPlayer

    @androidx.annotation.OptIn(androidx.media3.common.util.UnstableApi::class)
    override fun onCreate() {
        super.onCreate()
        
        val audioAttributes = AudioAttributes.Builder()
            .setContentType(C.AUDIO_CONTENT_TYPE_MUSIC)
            .setUsage(C.USAGE_MEDIA)
            .build()
            
        exoPlayer = ExoPlayer.Builder(this)
            .setAudioAttributes(audioAttributes, true)
            .setHandleAudioBecomingNoisy(true)
            .build()

        val intent = packageManager.getLaunchIntentForPackage(packageName)?.apply {
            flags = Intent.FLAG_ACTIVITY_SINGLE_TOP or Intent.FLAG_ACTIVITY_CLEAR_TOP
        }
        val pendingIntent = PendingIntent.getActivity(
            this, 0, intent,
            PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT
        )

        mediaSession = MediaSession.Builder(this, exoPlayer)
            .setSessionActivity(pendingIntent)
            .build()
    }

    override fun onGetSession(controllerInfo: MediaSession.ControllerInfo): MediaSession? = mediaSession

    override fun onDestroy() {
        mediaSession?.run {
            player.release()
            release()
            mediaSession = null
        }
        super.onDestroy()
    }
}
"@

Write-File "app/src/main/java/com/alok/music/player/MusicController.kt" @"
package com.alok.music.player

import android.content.ComponentName
import android.content.Context
import androidx.media3.common.MediaItem
import androidx.media3.common.MediaMetadata
import androidx.media3.common.Player
import androidx.media3.session.MediaController
import androidx.media3.session.SessionToken
import com.alok.music.data.model.Song
import com.google.common.util.concurrent.MoreExecutors
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.StateFlow
import kotlinx.coroutines.flow.asStateFlow

class MusicController(private val context: Context) {

    private var mediaController: MediaController? = null

    private val _currentSong = MutableStateFlow<Song?>(null)
    val currentSong: StateFlow<Song?> = _currentSong.asStateFlow()

    private val _isPlaying = MutableStateFlow(false)
    val isPlaying: StateFlow<Boolean> = _isPlaying.asStateFlow()

    private val _currentPosition = MutableStateFlow(0L)
    val currentPosition: StateFlow<Long> = _currentPosition.asStateFlow()
    
    private val _duration = MutableStateFlow(0L)
    val duration: StateFlow<Long> = _duration.asStateFlow()

    init {
        initController()
    }

    private fun initController() {
        val sessionToken = SessionToken(
            context,
            ComponentName(context, MusicPlaybackService::class.java)
        )
        val controllerFuture = MediaController.Builder(context, sessionToken).buildAsync()
        controllerFuture.addListener(
            {
                mediaController = controllerFuture.get()
                setupPlayerListener()
            },
            MoreExecutors.directExecutor()
        )
    }

    private fun setupPlayerListener() {
        mediaController?.addListener(object : Player.Listener {
            override fun onMediaItemTransition(mediaItem: MediaItem?, reason: Int) {
                super.onMediaItemTransition(mediaItem, reason)
                updateCurrentSong(mediaItem)
            }

            override fun onIsPlayingChanged(isPlaying: Boolean) {
                super.onIsPlayingChanged(isPlaying)
                _isPlaying.value = isPlaying
            }
            
            override fun onPlaybackStateChanged(playbackState: Int) {
                if (playbackState == Player.STATE_READY) {
                    _duration.value = mediaController?.duration ?: 0L
                }
            }
        })
    }

    private fun updateCurrentSong(mediaItem: MediaItem?) {
        if (mediaItem == null) {
            _currentSong.value = null
            return
        }
        val metadata = mediaItem.mediaMetadata
        _currentSong.value = Song(
            id = mediaItem.mediaId,
            title = metadata.title?.toString() ?: "Unknown",
            artist = metadata.artist?.toString() ?: "Unknown",
            path = mediaItem.localConfiguration?.uri?.toString() ?: "",
            albumArtUri = metadata.artworkUri?.toString()
        )
    }

    fun playSongs(songs: List<Song>, startIndex: Int = 0) {
        val mediaItems = songs.map { song ->
            MediaItem.Builder()
                .setMediaId(song.id)
                .setUri(song.path)
                .setMediaMetadata(
                    MediaMetadata.Builder()
                        .setTitle(song.title)
                        .setArtist(song.artist)
                        .setArtworkUri(song.albumArtUri?.let { android.net.Uri.parse(it) })
                        .build()
                )
                .build()
        }
        
        mediaController?.setMediaItems(mediaItems, startIndex, C.TIME_UNSET)
        mediaController?.prepare()
        mediaController?.play()
    }
    
    fun playTermuxSong(song: Song) {
        val mediaItem = MediaItem.Builder()
                .setMediaId(song.id)
                .setUri(song.path)
                .setMediaMetadata(
                    MediaMetadata.Builder()
                        .setTitle(song.title)
                        .setArtist(song.artist)
                        .build()
                )
                .build()
        mediaController?.addMediaItem(mediaItem)
        // If not playing, start it
        if (mediaController?.playbackState == Player.STATE_IDLE || mediaController?.playbackState == Player.STATE_ENDED) {
            mediaController?.prepare()
            mediaController?.play()
        } else {
             // Jump to newly added song if needed, for simplicity let's assume it just plays it
             val size = mediaController?.mediaItemCount ?: 1
             mediaController?.seekToDefaultPosition(size - 1)
             mediaController?.play()
        }
    }

    fun togglePlayPause() {
        mediaController?.let {
            if (it.isPlaying) it.pause() else it.play()
        }
    }

    fun skipToNext() = mediaController?.seekToNext()
    fun skipToPrevious() = mediaController?.seekToPrevious()
    
    fun seekTo(position: Long) {
        mediaController?.seekTo(position)
    }

    fun updateProgress(position: Long) {
        _currentPosition.value = position
        _duration.value = mediaController?.duration ?: 0L
    }
}
"@

Write-File "app/src/main/java/com/alok/music/data/repository/LocalMusicRepository.kt" @"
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
"@

Write-File "app/src/main/java/com/alok/music/data/network/TermuxApiService.kt" @"
package com.alok.music.data.network

import retrofit2.Retrofit
import retrofit2.converter.gson.GsonConverterFactory
import retrofit2.http.GET
import retrofit2.http.Query

data class TermuxSearchResponse(
    val title: String,
    val path: String
)

interface TermuxApiService {
    @GET("search")
    suspend fun searchSong(@Query("song") query: String): TermuxSearchResponse

    companion object {
        private const val BASE_URL = "http://127.0.0.1:8000/"

        fun create(): TermuxApiService {
            return Retrofit.Builder()
                .baseUrl(BASE_URL)
                .addConverterFactory(GsonConverterFactory.create())
                .build()
                .create(TermuxApiService::class.java)
        }
    }
}
"@

Write-File "app/src/main/java/com/alok/music/ui/viewmodels/SharedViewModel.kt" @"
package com.alok.music.ui.viewmodels

import android.app.Application
import android.content.Intent
import android.net.Uri
import androidx.lifecycle.AndroidViewModel
import androidx.lifecycle.viewModelScope
import com.alok.music.data.model.Song
import com.alok.music.data.network.TermuxApiService
import com.alok.music.data.repository.LocalMusicRepository
import com.alok.music.player.MusicController
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.StateFlow
import kotlinx.coroutines.flow.asStateFlow
import kotlinx.coroutines.launch

class SharedViewModel(application: Application) : AndroidViewModel(application) {

    private val localRepo = LocalMusicRepository(application)
    private val termuxApi = TermuxApiService.create()
    val musicController = MusicController(application)

    private val _localSongs = MutableStateFlow<List<Song>>(emptyList())
    val localSongs: StateFlow<List<Song>> = _localSongs.asStateFlow()

    private val _isScanning = MutableStateFlow(false)
    val isScanning: StateFlow<Boolean> = _isScanning.asStateFlow()
    
    private val _termuxSearchState = MutableStateFlow<String>("")
    val termuxSearchState: StateFlow<String> = _termuxSearchState.asStateFlow()

    fun scanFolder(uri: Uri) {
        viewModelScope.launch {
            _isScanning.value = true
            // Persist permission
            val takeFlags: Int = Intent.FLAG_GRANT_READ_URI_PERMISSION
            getApplication<Application>().contentResolver.takePersistableUriPermission(uri, takeFlags)
            
            val songs = localRepo.scanFolder(uri)
            _localSongs.value = songs
            _isScanning.value = false
        }
    }

    fun playSong(song: Song, allSongs: List<Song>) {
        val index = allSongs.indexOf(song).takeIf { it >= 0 } ?: 0
        musicController.playSongs(allSongs, index)
    }

    fun searchTermux(query: String) {
        viewModelScope.launch {
            _termuxSearchState.value = "Loading..."
            try {
                val response = termuxApi.searchSong(query)
                val song = Song(
                    id = response.path,
                    title = response.title,
                    artist = "Termux Download",
                    path = response.path,
                    isLocal = false
                )
                musicController.playTermuxSong(song)
                _termuxSearchState.value = "Playing \${response.title}"
            } catch (e: Exception) {
                _termuxSearchState.value = "Error: \${e.message}"
            }
        }
    }
}
"@
