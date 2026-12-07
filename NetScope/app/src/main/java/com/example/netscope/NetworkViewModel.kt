package com.example.netscope

import android.app.Application
import androidx.lifecycle.AndroidViewModel
import androidx.lifecycle.viewModelScope
import com.example.netscope.data.CellularInfo
import com.example.netscope.data.NetworkRepository
import com.example.netscope.data.StandardSupport
import com.example.netscope.data.Throughput
import com.example.netscope.data.WifiSnapshot
import kotlinx.coroutines.Job
import kotlinx.coroutines.delay
import kotlinx.coroutines.isActive
import kotlinx.coroutines.launch
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.StateFlow
import kotlinx.coroutines.flow.asStateFlow
import kotlinx.coroutines.flow.update

data class UiState(
    val cellular: CellularInfo = CellularInfo(),
    val wifi: WifiSnapshot = WifiSnapshot(),
    val standards: List<StandardSupport> = emptyList(),
    val throughput: Throughput = Throughput(),
    val lastUpdated: Long = 0L,
    val permissionDenied: Boolean = false,
)

class NetworkViewModel(app: Application) : AndroidViewModel(app) {

    private val repository = NetworkRepository(app)
    private val _uiState = MutableStateFlow(UiState())
    val uiState: StateFlow<UiState> = _uiState.asStateFlow()

    private var pollJob: Job? = null
    private var started = false

    fun start() {
        if (started) return
        started = true
        repository.startMonitoring()
        pollJob = viewModelScope.launch {
            while (isActive) {
                refreshOnce()
                delay(1000L)
            }
        }
    }

    fun setPermissionDenied(denied: Boolean) {
        _uiState.update { it.copy(permissionDenied = denied) }
        if (denied) start()
    }

    fun refresh() {
        refreshOnce()
        repository.requestWifiScan()
    }

    private fun refreshOnce() {
        val cellular = runCatching { repository.readCellular() }
            .getOrElse { CellularInfo(error = it.message ?: "读取蜂窝网络失败") }
        val wifi = runCatching { repository.readWifi() }
            .getOrElse { WifiSnapshot(error = it.message ?: "读取 WiFi 信息失败") }
        val standards = runCatching { repository.readStandards(wifi) }.getOrDefault(emptyList())
        val throughput = runCatching { repository.sampleThroughput() }.getOrDefault(Throughput())

        _uiState.update {
            it.copy(
                cellular = cellular,
                wifi = wifi,
                standards = standards,
                throughput = throughput,
                lastUpdated = System.currentTimeMillis(),
            )
        }
    }

    override fun onCleared() {
        pollJob?.cancel()
        repository.stopMonitoring()
        super.onCleared()
    }
}
