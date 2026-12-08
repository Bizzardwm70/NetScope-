package com.example.netscope.data

/** 单个小区（5G / 4G / 3G / 2G）的可展示信息 */
data class CellDisplay(
    val technology: String,
    val band: String,
    val frequency: String,
    val arfcn: Int? = null,
    val pci: Int? = null,
    val cellId: String? = null,
    val plmn: String? = null,
    val rsrp: Int? = null,
    val rsrq: Int? = null,
    val sinr: Int? = null,
    val rssi: Int? = null,
    val serving: Boolean = false,
)

/** 信号测量值，单位 dBm / dB */
data class SignalInfo(
    val level: Int? = null,
    val dbm: Int? = null,
    val nrRsrp: Int? = null,
    val nrRsrq: Int? = null,
    val nrSinr: Int? = null,
    val lteRsrp: Int? = null,
    val lteRsrq: Int? = null,
    val lteSinr: Int? = null,
    val lteRssi: Int? = null,
)

data class CellularInfo(
    val operator: String = "—",
    val simOperator: String = "—",
    val actualNetwork: String = "—",
    val displayNetwork: String = "—",
    val overrideNetwork: String = "—",
    val voiceNetwork: String = "—",
    val roaming: Boolean = false,
    val simState: String = "—",
    val estimatedDownKbps: Int? = null,
    val estimatedUpKbps: Int? = null,
    val signal: SignalInfo = SignalInfo(),
    val cells: List<CellDisplay> = emptyList(),
    val observedBands: List<String> = emptyList(),
    val error: String? = null,
)

data class ApInfo(
    val ssid: String,
    val standard: String,
    val band: String,
    val channel: Int?,
    val rssi: Int,
    val security: String,
)

data class WifiSnapshot(
    val connected: Boolean = false,
    val ssid: String = "—",
    val bssid: String = "—",
    val standard: String = "—",
    val linkSpeedMbps: Int? = null,
    val frequencyMhz: Int? = null,
    val band: String = "—",
    val channel: Int? = null,
    val rssi: Int? = null,
    val security: String = "—",
    val ipAddress: String = "—",
    val gateway: String = "—",
    val dns: List<String> = emptyList(),
    val mac: String = "—",
    val isWifiActive: Boolean = false,
    val has6GHzAp: Boolean = false,
    val nearby: List<ApInfo> = emptyList(),
    /** 全量扫描结果，用于信道强度图；nearby 仅展示最强的 8 个 */
    val scanAll: List<ApInfo> = emptyList(),
    val error: String? = null,
)

/** supported = null 表示当前系统版本无法查询 */
data class StandardSupport(
    val name: String,
    val ieee: String,
    val supported: Boolean?,
    val note: String,
    val active: Boolean = false,
)

data class Throughput(
    val mobileDownMbps: Float = 0f,
    val mobileUpMbps: Float = 0f,
    val wifiDownMbps: Float = 0f,
    val wifiUpMbps: Float = 0f,
)
