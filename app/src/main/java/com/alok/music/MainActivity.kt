package com.alok.music

import android.os.Bundle
import androidx.activity.ComponentActivity
import androidx.activity.compose.setContent
import androidx.activity.viewModels
import com.alok.music.ui.screens.MainScreen
import com.alok.music.ui.theme.AlokMusicTheme
import com.alok.music.ui.viewmodels.SharedViewModel

class MainActivity : ComponentActivity() {
    private val viewModel: SharedViewModel by viewModels()

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        setContent {
            AlokMusicTheme {
                MainScreen(viewModel = viewModel)
            }
        }
    }
}
