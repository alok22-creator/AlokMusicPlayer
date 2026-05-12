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

Write-File "app/src/main/java/com/alok/music/ui/screens/MainScreen.kt" @"
package com.alok.music.ui.screens

import androidx.compose.animation.AnimatedVisibility
import androidx.compose.animation.core.tween
import androidx.compose.animation.slideInVertically
import androidx.compose.animation.slideOutVertically
import androidx.compose.foundation.background
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.*
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.filled.Home
import androidx.compose.material.icons.filled.LibraryMusic
import androidx.compose.material.icons.filled.Search
import androidx.compose.material3.*
import androidx.compose.runtime.*
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.vector.ImageVector
import androidx.compose.ui.unit.dp
import androidx.navigation.compose.NavHost
import androidx.navigation.compose.composable
import androidx.navigation.compose.currentBackStackEntryAsState
import androidx.navigation.compose.rememberNavController
import com.alok.music.ui.theme.SpotifyBlack
import com.alok.music.ui.theme.SpotifyDarkGray
import com.alok.music.ui.viewmodels.SharedViewModel
import kotlinx.coroutines.launch

sealed class Screen(val route: String, val title: String, val icon: ImageVector) {
    object Home : Screen("home", "Home", Icons.Filled.Home)
    object Search : Screen("search", "Search", Icons.Filled.Search)
    object Library : Screen("library", "Library", Icons.Filled.LibraryMusic)
}

@OptIn(ExperimentalMaterial3Api::class)
@Composable
fun MainScreen(viewModel: SharedViewModel) {
    val navController = rememberNavController()
    val items = listOf(Screen.Home, Screen.Search, Screen.Library)
    val bottomSheetState = rememberStandardBottomSheetState(
        initialValue = SheetValue.PartiallyExpanded,
        skipHiddenState = false
    )
    val scaffoldState = rememberBottomSheetScaffoldState(bottomSheetState = bottomSheetState)
    val coroutineScope = rememberCoroutineScope()
    
    val currentSong by viewModel.musicController.currentSong.collectAsState()

    BottomSheetScaffold(
        scaffoldState = scaffoldState,
        sheetPeekHeight = if (currentSong != null) 72.dp else 0.dp,
        sheetContainerColor = Color.Transparent,
        sheetDragHandle = null,
        sheetContent = {
            if (currentSong != null) {
                PlayerSheetContent(
                    viewModel = viewModel,
                    bottomSheetState = bottomSheetState,
                    onExpand = {
                        coroutineScope.launch { bottomSheetState.expand() }
                    },
                    onCollapse = {
                        coroutineScope.launch { bottomSheetState.partialExpand() }
                    }
                )
            }
        }
    ) { innerPadding ->
        Scaffold(
            bottomBar = {
                NavigationBar(
                    containerColor = SpotifyBlack,
                    contentColor = Color.White
                ) {
                    val navBackStackEntry by navController.currentBackStackEntryAsState()
                    val currentRoute = navBackStackEntry?.destination?.route
                    items.forEach { screen ->
                        NavigationBarItem(
                            icon = { Icon(screen.icon, contentDescription = screen.title) },
                            label = { Text(screen.title) },
                            selected = currentRoute == screen.route,
                            onClick = {
                                navController.navigate(screen.route) {
                                    popUpTo(navController.graph.startDestinationId) { saveState = true }
                                    launchSingleTop = true
                                    restoreState = true
                                }
                            },
                            colors = NavigationBarItemDefaults.colors(
                                selectedIconColor = Color.White,
                                unselectedIconColor = Color.Gray,
                                selectedTextColor = Color.White,
                                unselectedTextColor = Color.Gray,
                                indicatorColor = SpotifyDarkGray
                            )
                        )
                    }
                }
            }
        ) { padding ->
            Box(modifier = Modifier
                .padding(padding)
                .padding(bottom = if (currentSong != null) 72.dp else 0.dp)) {
                NavHost(navController = navController, startDestination = Screen.Home.route) {
                    composable(Screen.Home.route) { HomeScreen(viewModel) }
                    composable(Screen.Search.route) { SearchScreen(viewModel) }
                    composable(Screen.Library.route) { LibraryScreen(viewModel) }
                }
            }
        }
    }
}
"@

Write-File "app/src/main/java/com/alok/music/ui/screens/PlayerSheetContent.kt" @"
package com.alok.music.ui.screens

import androidx.compose.animation.Crossfade
import androidx.compose.foundation.background
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.*
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.filled.Pause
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
                imageVector = if (isPlaying) Icons.Filled.Pause else Icons.Filled.PlayArrow,
                contentDescription = "Play/Pause",
                tint = Color.White,
                modifier = Modifier.size(32.dp)
            )
        }
    }
}
"@

Write-File "app/src/main/java/com/alok/music/ui/screens/FullPlayerScreen.kt" @"
package com.alok.music.ui.screens

import androidx.compose.foundation.background
import androidx.compose.foundation.layout.*
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.filled.KeyboardArrowDown
import androidx.compose.material.icons.filled.Pause
import androidx.compose.material.icons.filled.PlayArrow
import androidx.compose.material.icons.filled.SkipNext
import androidx.compose.material.icons.filled.SkipPrevious
import androidx.compose.material3.*
import androidx.compose.runtime.Composable
import androidx.compose.runtime.collectAsState
import androidx.compose.runtime.getValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.graphics.Brush
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.unit.dp
import com.alok.music.ui.theme.SpotifyBlack
import com.alok.music.ui.theme.SpotifyGreen
import com.alok.music.ui.viewmodels.SharedViewModel

@Composable
fun FullPlayerScreen(
    viewModel: SharedViewModel,
    onCollapse: () -> Unit
) {
    val currentSong by viewModel.musicController.currentSong.collectAsState()
    val isPlaying by viewModel.musicController.isPlaying.collectAsState()
    val currentPos by viewModel.musicController.currentPosition.collectAsState()
    val duration by viewModel.musicController.duration.collectAsState()

    Box(
        modifier = Modifier
            .fillMaxSize()
            .background(
                brush = Brush.verticalGradient(
                    colors = listOf(Color(0xFF4A4A4A), SpotifyBlack) // Gradient background
                )
            )
    ) {
        Column(
            modifier = Modifier
                .fillMaxSize()
                .padding(24.dp)
        ) {
            // Top Bar
            IconButton(onClick = onCollapse) {
                Icon(
                    imageVector = Icons.Filled.KeyboardArrowDown,
                    contentDescription = "Collapse",
                    tint = Color.White,
                    modifier = Modifier.size(36.dp)
                )
            }
            
            Spacer(modifier = Modifier.weight(1f))

            // Album Art
            Box(
                modifier = Modifier
                    .fillMaxWidth()
                    .aspectRatio(1f)
                    .clip(RoundedCornerShape(8.dp))
                    .background(Color.Gray)
            )

            Spacer(modifier = Modifier.height(32.dp))

            // Title & Artist
            Text(
                text = currentSong?.title ?: "Unknown",
                color = Color.White,
                style = MaterialTheme.typography.headlineMedium,
                fontWeight = FontWeight.Bold,
                maxLines = 1
            )
            Text(
                text = currentSong?.artist ?: "Unknown Artist",
                color = Color.LightGray,
                style = MaterialTheme.typography.titleMedium,
                maxLines = 1
            )

            Spacer(modifier = Modifier.height(24.dp))

            // Seekbar
            Slider(
                value = currentPos.toFloat(),
                valueRange = 0f..(duration.coerceAtLeast(1L).toFloat()),
                onValueChange = { viewModel.musicController.seekTo(it.toLong()) },
                colors = SliderDefaults.colors(
                    thumbColor = Color.White,
                    activeTrackColor = Color.White,
                    inactiveTrackColor = Color.DarkGray
                ),
                modifier = Modifier.fillMaxWidth()
            )

            // Controls
            Row(
                modifier = Modifier.fillMaxWidth(),
                horizontalArrangement = Arrangement.SpaceEvenly,
                verticalAlignment = Alignment.CenterVertically
            ) {
                IconButton(onClick = { viewModel.musicController.skipToPrevious() }) {
                    Icon(Icons.Filled.SkipPrevious, "Previous", tint = Color.White, modifier = Modifier.size(48.dp))
                }
                
                Box(
                    modifier = Modifier
                        .size(64.dp)
                        .clip(CircleShape)
                        .background(SpotifyGreen),
                    contentAlignment = Alignment.Center
                ) {
                    IconButton(onClick = { viewModel.musicController.togglePlayPause() }) {
                        Icon(
                            imageVector = if (isPlaying) Icons.Filled.Pause else Icons.Filled.PlayArrow,
                            contentDescription = "Play/Pause",
                            tint = Color.Black,
                            modifier = Modifier.size(36.dp)
                        )
                    }
                }
                
                IconButton(onClick = { viewModel.musicController.skipToNext() }) {
                    Icon(Icons.Filled.SkipNext, "Next", tint = Color.White, modifier = Modifier.size(48.dp))
                }
            }
            
            Spacer(modifier = Modifier.weight(1f))
        }
    }
}
"@

Write-File "app/src/main/java/com/alok/music/ui/screens/HomeScreen.kt" @"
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
"@

Write-File "app/src/main/java/com/alok/music/ui/screens/SearchScreen.kt" @"
package com.alok.music.ui.screens

import androidx.compose.foundation.background
import androidx.compose.foundation.layout.*
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.filled.Search
import androidx.compose.material3.*
import androidx.compose.runtime.*
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.unit.dp
import com.alok.music.ui.theme.SpotifyBlack
import com.alok.music.ui.theme.SpotifyDarkGray
import com.alok.music.ui.viewmodels.SharedViewModel

@OptIn(ExperimentalMaterial3Api::class)
@Composable
fun SearchScreen(viewModel: SharedViewModel) {
    var query by remember { mutableStateOf("") }
    val termuxState by viewModel.termuxSearchState.collectAsState()

    Column(
        modifier = Modifier
            .fillMaxSize()
            .background(SpotifyBlack)
            .padding(16.dp)
    ) {
        Spacer(modifier = Modifier.height(16.dp))
        Text(
            text = "Search Termux",
            style = MaterialTheme.typography.headlineMedium,
            color = Color.White,
            fontWeight = FontWeight.Bold
        )
        
        Spacer(modifier = Modifier.height(24.dp))

        TextField(
            value = query,
            onValueChange = { query = it },
            modifier = Modifier.fillMaxWidth(),
            shape = RoundedCornerShape(8.dp),
            colors = TextFieldDefaults.textFieldColors(
                containerColor = SpotifyDarkGray,
                focusedTextColor = Color.White,
                unfocusedTextColor = Color.White,
                focusedIndicatorColor = Color.Transparent,
                unfocusedIndicatorColor = Color.Transparent
            ),
            placeholder = { Text("Search song via Termux Api...", color = Color.Gray) },
            leadingIcon = { Icon(Icons.Filled.Search, contentDescription = "Search", tint = Color.Gray) }
        )

        Spacer(modifier = Modifier.height(16.dp))

        Button(
            onClick = { viewModel.searchTermux(query) },
            modifier = Modifier.fillMaxWidth(),
            colors = ButtonDefaults.buttonColors(containerColor = com.alok.music.ui.theme.SpotifyGreen)
        ) {
            Text("Search & Play", color = SpotifyBlack, fontWeight = FontWeight.Bold)
        }

        Spacer(modifier = Modifier.height(32.dp))

        if (termuxState.isNotEmpty()) {
            Text(
                text = termuxState,
                color = Color.LightGray,
                style = MaterialTheme.typography.bodyLarge
            )
        }
    }
}
"@

Write-File "app/src/main/java/com/alok/music/ui/screens/LibraryScreen.kt" @"
package com.alok.music.ui.screens

import androidx.compose.foundation.background
import androidx.compose.foundation.layout.*
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.unit.dp
import com.alok.music.ui.theme.SpotifyBlack
import com.alok.music.ui.viewmodels.SharedViewModel

@Composable
fun LibraryScreen(viewModel: SharedViewModel) {
    Column(
        modifier = Modifier
            .fillMaxSize()
            .background(SpotifyBlack)
            .padding(16.dp)
    ) {
        Spacer(modifier = Modifier.height(16.dp))
        Text(
            text = "Your Library",
            style = MaterialTheme.typography.headlineMedium,
            color = Color.White,
            fontWeight = FontWeight.Bold
        )
        Text(
            text = "Nothing here yet.",
            color = Color.Gray,
            modifier = Modifier.padding(top = 16.dp)
        )
    }
}
"@
