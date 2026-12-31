package com.example.netscope.ui.theme

import androidx.compose.foundation.isSystemInDarkTheme
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.darkColorScheme
import androidx.compose.material3.lightColorScheme
import androidx.compose.runtime.Composable
import androidx.compose.ui.graphics.Color

private val DarkColors = darkColorScheme(
    primary = Blue80,
    onPrimary = Color(0xFF0B1220),
    secondary = Teal80,
    tertiary = Teal80,
    surface = SurfaceDark,
    surfaceContainerLow = CardDark,
    surfaceContainerHigh = TileDark,
    outlineVariant = Color(0xFF263449),
)

private val LightColors = lightColorScheme(
    primary = Blue40,
    secondary = Teal40,
    tertiary = Teal40,
    surface = SurfaceLight,
    surfaceContainerLow = CardLight,
    surfaceContainerHigh = TileLight,
    outlineVariant = Color(0xFFE2E8F0),
)

@Composable
fun NetScopeTheme(
    darkTheme: Boolean = isSystemInDarkTheme(),
    content: @Composable () -> Unit,
) {
    MaterialTheme(
        colorScheme = if (darkTheme) DarkColors else LightColors,
        typography = Typography,
        content = content,
    )
}
