import Foundation

/// 蜂窝网络快照。iOS 公开 API 只能读到制式与运营商，不含小区 ID / ARFCN / 信号 dBm。
struct CellularSnapshot {
    var radioTechnologyRaw: String = ""
    var radioTechnology: String = "—"
    var generation: String = "—"
    var carrierName: String = "—"
    var mcc: String = "—"
    var mnc: String = "—"
    var isoCountry: String = "—"
    var serviceCount: Int = 0
    var registeredServices: [String] = []
}

/// Wi-Fi 快照。iOS 不提供协商速率、信道、频段、Wi-Fi 标准。
struct WifiSnapshot {
    var connected: Bool = false
    var ssid: String = "—"
    var bssid: String = "—"
    var ipAddress: String = "—"
    var subnetMask: String = "—"
    var routerAddress: String = "—"
    var ssidPermissionGranted: Bool = false
}

/// 当前网络路径摘要
struct PathSnapshot {
    var summary: String = "—"
    var isWifi: Bool = false
    var isCellular: Bool = false
    var isEthernet: Bool = false
    var isExpensive: Bool = false
    var satisfiesConstrained: Bool = false
    var status: String = "—"
}

/// 能力说明条目
struct CapabilityNote: Identifiable {
    let id = UUID()
    let title: String
    let detail: String
    let available: Bool
}
