package com.example.netscope

import android.Manifest
import android.content.pm.PackageManager
import android.os.Bundle
import androidx.activity.ComponentActivity
import androidx.activity.compose.rememberLauncherForActivityResult
import androidx.activity.compose.setContent
import androidx.activity.result.contract.ActivityResultContracts
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.padding
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.filled.Lan
import androidx.compose.material.icons.filled.SignalCellularAlt
import androidx.compose.material.icons.filled.Speed
import androidx.compose.material.icons.filled.Wifi
import androidx.compose.material3.ExperimentalMaterial3Api
import androidx.compose.material3.Icon
import androidx.compose.material3.NavigationBar
import androidx.compose.material3.NavigationBarItem
import androidx.compose.material3.Scaffold
import androidx.compose.material3.Text
import androidx.compose.material3.TopAppBar
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableIntStateOf
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.runtime.setValue
import androidx.compose.ui.Modifier
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.unit.dp
import androidx.core.content.ContextCompat
import androidx.lifecycle.compose.collectAsStateWithLifecycle
import androidx.lifecycle.viewmodel.compose.viewModel
import com.example.netscope.ui.screens.CellularScreen
import com.example.netscope.ui.screens.ProtocolsScreen
import com.example.netscope.ui.screens.SpeedTestScreen
import com.example.netscope.ui.screens.WifiScreen
import com.example.netscope.ui.theme.NetScopeTheme

class MainActivity : ComponentActivity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        setContent {
            NetScopeTheme {
                NetworkApp()
            }
        }
    }
}

private val REQUIRED_PERMISSIONS = arrayOf(
    Manifest.permission.READ_PHONE_STATE,
    Manifest.permission.ACCESS_FINE_LOCATION,
    Manifest.permission.ACCESS_COARSE_LOCATION,
)

private data class TabItem(val label: String, val icon: androidx.compose.ui.graphics.vector.ImageVector)

@OptIn(ExperimentalMaterial3Api::class)
@Composable
fun NetworkApp(viewModel: NetworkViewModel = viewModel()) {
    val state by viewModel.uiState.collectAsStateWithLifecycle()
    val context = LocalContext.current
    val tabs = listOf(
        TabItem("蜂窝", Icons.Default.SignalCellularAlt),
        TabItem("WiFi", Icons.Default.Wifi),
        TabItem("测速", Icons.Default.Speed),
        TabItem("协议", Icons.Default.Lan),
    )
    var selectedTab by rememberSaveable { mutableIntStateOf(2) }
    var permissionRequested by rememberSaveable { mutableStateOf(false) }

    val permissionLauncher = rememberLauncherForActivityResult(
        ActivityResultContracts.RequestMultiplePermissions(),
    ) { results ->
        viewModel.setPermissionDenied(results.values.none { it })
        viewModel.start()
    }

    LaunchedEffect(Unit) {
        val allGranted = REQUIRED_PERMISSIONS.all {
            ContextCompat.checkSelfPermission(context, it) == PackageManager.PERMISSION_GRANTED
        }
        if (allGranted) {
            viewModel.start()
        } else if (!permissionRequested) {
            permissionRequested = true
            permissionLauncher.launch(REQUIRED_PERMISSIONS)
        }
    }

    Scaffold(
        topBar = {
            TopAppBar(title = { Text("NetScope") })
        },
        bottomBar = {
            NavigationBar {
                tabs.forEachIndexed { index, tab ->
                    NavigationBarItem(
                        selected = selectedTab == index,
                        onClick = { selectedTab = index },
                        icon = { Icon(tab.icon, contentDescription = null) },
                        label = { Text(tab.label) },
                    )
                }
            }
        },
    ) { innerPadding ->
        Column(modifier = Modifier.fillMaxSize().padding(innerPadding)) {
            if (state.permissionDenied) {
                androidx.compose.material3.TextButton(
                    onClick = { permissionLauncher.launch(REQUIRED_PERMISSIONS) },
                    modifier = Modifier.padding(horizontal = 16.dp),
                ) { Text("授予权限以查看小区与频段") }
            }

            when (selectedTab) {
                0 -> CellularScreen(state.cellular, state.throughput, state.deviceProfile)
                1 -> WifiScreen(state.wifi, state.standards, state.throughput)
                2 -> SpeedTestScreen(
                    state = state,
                    onConfigChange = { viewModel.updateConfig(it) },
                    onStart = { viewModel.startSpeedTest(it) },
                    onStop = { viewModel.stopSpeedTest() },
                    onApplyConf = { viewModel.applyConf(it) },
                )
                3 -> ProtocolsScreen(state.cellular)
            }
        }
    }
}
