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

    private val prefs = application.getSharedPreferences("alok_music_prefs", android.content.Context.MODE_PRIVATE)

    init {
        val savedUri = prefs.getString("saved_music_folder", null)
        if (savedUri != null) {
            viewModelScope.launch {
                _isScanning.value = true
                try {
                    val songs = localRepo.scanFolder(Uri.parse(savedUri))
                    _localSongs.value = songs
                } catch (e: Exception) {
                    e.printStackTrace()
                } finally {
                    _isScanning.value = false
                }
            }
        }
    }

    fun scanFolder(uri: Uri) {
        viewModelScope.launch {
            _isScanning.value = true
            try {
                // Persist permission
                val takeFlags: Int = Intent.FLAG_GRANT_READ_URI_PERMISSION
                getApplication<Application>().contentResolver.takePersistableUriPermission(uri, takeFlags)
                
                prefs.edit().putString("saved_music_folder", uri.toString()).apply()
                
                val songs = localRepo.scanFolder(uri)
                _localSongs.value = songs
            } catch (e: Exception) {
                e.printStackTrace()
            } finally {
                _isScanning.value = false
            }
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
                _termuxSearchState.value = "Playing ${response.title}"
            } catch (e: Exception) {
                _termuxSearchState.value = "Error: ${e.message}"
            }
        }
    }
}
