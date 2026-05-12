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
