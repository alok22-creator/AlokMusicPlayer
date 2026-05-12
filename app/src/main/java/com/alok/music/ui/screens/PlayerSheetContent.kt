package com.alok.music.ui.screens

import androidx.compose.animation.Crossfade
import androidx.compose.foundation.background
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.*
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.filled.Close
import androidx.compose.material.icons.filled.PlayArrow
import androidx.compose.material3.*
import androidx.compose.runtime.Composable
import androidx.compose.runtime.collectAsState
import androidx.compose.runtime.getValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.unit.dp
import com.alok.music.ui.theme.SpotifyDarkGray
import com.alok.music.ui.viewmodels.SharedViewModel

@OptIn(ExperimentalMaterial3Api::class)
@Composable
fun PlayerSheetContent(
    viewModel: SharedViewModel,
    bottomSheetState: SheetState,
    onExpand: () -> Unit,
    onCollapse: () -> Unit
) {
    val progress = if (bottomSheetState.targetValue == SheetValue.Expanded) 1f else 0f
    
    Crossfade(targetState = progress > 0.5f) { isExpanded ->
        if (isExpanded) {
            FullPlayerScreen(viewModel = viewModel, onCollapse = onCollapse)
        } else {
            MiniPlayer(viewModel = viewModel, onExpand = onExpand)
        }
    }
}

@Composable
fun MiniPlayer(
    viewModel: SharedViewModel,
    onExpand: () -> Unit
) {
    val currentSong by viewModel.musicController.currentSong.collectAsState()
    val isPlaying by viewModel.musicController.isPlaying.collectAsState()

    Row(
        modifier = Modifier
            .fillMaxWidth()
            .height(72.dp)
            .background(SpotifyDarkGray)
            .clickable { onExpand() }
            .padding(horizontal = 16.dp),
        verticalAlignment = Alignment.CenterVertically
    ) {
        // Simple Placeholder for Album Art
        Box(
            modifier = Modifier
                .size(48.dp)
                .background(Color.Gray)
        )
        
        Spacer(modifier = Modifier.width(12.dp))
        
        Column(modifier = Modifier.weight(1f)) {
            Text(
                text = currentSong?.title ?: "Unknown",
                color = Color.White,
                style = MaterialTheme.typography.bodyLarge,
                maxLines = 1
            )
            Text(
                text = currentSong?.artist ?: "Unknown",
                color = Color.LightGray,
                style = MaterialTheme.typography.bodySmall,
                maxLines = 1
            )
        }

        IconButton(onClick = { viewModel.musicController.togglePlayPause() }) {
            Icon(
                imageVector = if (isPlaying) Icons.Filled.Close else Icons.Filled.PlayArrow,
                contentDescription = "Play/Pause",
                tint = Color.White,
                modifier = Modifier.size(32.dp)
            )
        }
    }
}
