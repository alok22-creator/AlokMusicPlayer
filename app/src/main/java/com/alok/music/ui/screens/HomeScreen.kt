package com.alok.music.ui.screens

import android.app.Activity
import android.content.Intent
import androidx.activity.compose.rememberLauncherForActivityResult
import androidx.activity.result.contract.ActivityResultContracts
import androidx.compose.foundation.background
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.*
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.items
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material3.*
import androidx.compose.runtime.*
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.unit.dp
import com.alok.music.data.model.Song
import com.alok.music.ui.theme.SpotifyBlack
import com.alok.music.ui.theme.SpotifyDarkGray
import com.alok.music.ui.viewmodels.SharedViewModel

@Composable
fun HomeScreen(viewModel: SharedViewModel) {
    val localSongs by viewModel.localSongs.collectAsState()
    val isScanning by viewModel.isScanning.collectAsState()

    val launcher = rememberLauncherForActivityResult(ActivityResultContracts.OpenDocumentTree()) { uri ->
        if (uri != null) {
            viewModel.scanFolder(uri)
        }
    }

    Column(
        modifier = Modifier
            .fillMaxSize()
            .background(SpotifyBlack)
            .padding(horizontal = 16.dp)
    ) {
        Spacer(modifier = Modifier.height(32.dp))
        Text(
            text = "Your Local Music",
            style = MaterialTheme.typography.headlineMedium,
            color = Color.White,
            fontWeight = FontWeight.Bold
        )
        
        Spacer(modifier = Modifier.height(16.dp))
        
        Button(
            onClick = { launcher.launch(null) },
            colors = ButtonDefaults.buttonColors(containerColor = SpotifyDarkGray),
            shape = RoundedCornerShape(20.dp)
        ) {
            Text("Select Folder", color = Color.White)
        }
        
        Spacer(modifier = Modifier.height(16.dp))

        if (isScanning) {
            CircularProgressIndicator(color = com.alok.music.ui.theme.SpotifyGreen, modifier = Modifier.align(Alignment.CenterHorizontally))
        }

        LazyColumn(
            modifier = Modifier.fillMaxSize()
        ) {
            items(localSongs) { song ->
                SongCard(song = song, onClick = {
                    viewModel.playSong(song, localSongs)
                })
            }
        }
    }
}

@Composable
fun SongCard(song: Song, onClick: () -> Unit) {
    Row(
        modifier = Modifier
            .fillMaxWidth()
            .clickable { onClick() }
            .padding(vertical = 8.dp),
        verticalAlignment = Alignment.CenterVertically
    ) {
        Box(
            modifier = Modifier
                .size(48.dp)
                .clip(RoundedCornerShape(4.dp))
                .background(Color.DarkGray)
        )
        Spacer(modifier = Modifier.width(16.dp))
        Column(modifier = Modifier.weight(1f)) {
            Text(
                text = song.title,
                color = Color.White,
                style = MaterialTheme.typography.bodyLarge,
                maxLines = 1
            )
            Text(
                text = song.artist,
                color = Color.Gray,
                style = MaterialTheme.typography.bodySmall,
                maxLines = 1
            )
        }
    }
}
