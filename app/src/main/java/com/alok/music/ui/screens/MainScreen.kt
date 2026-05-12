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
