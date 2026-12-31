package com.example.netscope

import android.app.Application
import androidx.lifecycle.AndroidViewModel
import androidx.lifecycle.viewModelScope
import com.example.netscope.data.CellularInfo
import com.example.netscope.data.DeviceProfile
import com.example.netscope.data.LinkInfo
import com.example.netscope.data.NetworkRepository
import com.example.netscope.data.SpeedConfig
import com.example.netscope.data.SpeedResult
import com.example.netscope.data.SpeedTester
import com.example.netscope.data.StandardSupport
import com.example.netscope.data.Throughput
import com.example.netscope.data.TrendPoint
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
    val deviceProfile: DeviceProfile = DeviceProfile(),
    val cellular: CellularInfo = CellularInfo(),
    val wifi: WifiSnapshot = WifiSnapshot(),
    val standards: List<StandardSupport> = emptyList(),
    val throughput: Throughput = Throughput(),
    val link: LinkInfo = LinkInfo(),
    val trend: List<TrendPoint> = emptyList(),
    val speedConfig: SpeedConfig = SpeedConfig(),
    val speedResult: SpeedResult = SpeedResult(),
    val lastUpdated: Long = 0L,
    val permissionDenied: Boolean = false,
)

class NetworkViewModel(app: Application) : AndroidViewModel(app) {

    private val repository = NetworkRepository(app)
    private val deviceProfile = DeviceProfile.detect(app)
    private val _uiState = MutableStateFlow(UiState(deviceProfile = deviceProfile))
    val uiState: StateFlow<UiState> = _uiState.asStateFlow()

    private var pollJob: Job? = null
    private var tester: SpeedTester? = null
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

    fun applyConf(text: String): SpeedConfig {
        val parsed = SpeedConfig.parse(text)
        if (parsed.errors.isEmpty()) {
            stopSpeedTest()
            _uiState.update { it.copy(speedConfig = parsed) }
        }
        return parsed
    }

    fun updateConfig(config: SpeedConfig) {
        stopSpeedTest()
        _uiState.update { it.copy(speedConfig = config.copy(errors = emptyList())) }
    }

    fun startSpeedTest(config: SpeedConfig) {
        stopSpeedTest()
        val tester = SpeedTester(config) { result ->
            _uiState.update { it.copy(speedResult = result) }
        }
        this.tester = tester
        _uiState.update {
            it.copy(
                speedConfig = config.copy(errors = emptyList()),
                speedResult = SpeedResult(phase = com.example.netscope.data.SpeedPhase.DOWNLOAD),
            )
        }
        tester.start()
    }

    fun stopSpeedTest() {
        tester?.stop()
        tester = null
    }

    private fun refreshOnce() {
        val cellular = runCatching { repository.readCellular() }
            .getOrElse { CellularInfo(error = it.message ?: "读取蜂窝网络失败") }
        val wifi = runCatching { repository.readWifi() }
            .getOrElse { WifiSnapshot(error = it.message ?: "读取 WiFi 信息失败") }
        val standards = runCatching { repository.readStandards(wifi) }.getOrDefault(emptyList())
        val throughput = runCatching { repository.sampleThroughput() }.getOrDefault(Throughput())
        val link = runCatching { repository.readLinkInfo(cellular, wifi, deviceProfile) }
            .getOrDefault(LinkInfo())

        val nonCellular = link.transport in setOf(
            "Wi-Fi", "以太网", "USB 网络共享", "蓝牙网络共享", "VPN", "Wi-Fi Aware", "卫星通信"
        )
        val down = if (nonCellular) throughput.wifiDownMbps else throughput.mobileDownMbps
        val up = if (nonCellular) throughput.wifiUpMbps else throughput.mobileUpMbps

        _uiState.update {
            it.copy(
                cellular = cellular,
                wifi = wifi,
                standards = standards,
                throughput = throughput,
                link = link,
                trend = (it.trend + TrendPoint(down, up)).takeLast(30),
                lastUpdated = System.currentTimeMillis(),
            )
        }
    }

    override fun onCleared() {
        pollJob?.cancel()
        tester?.stop()
        repository.stopMonitoring()
        super.onCleared()
    }
}
