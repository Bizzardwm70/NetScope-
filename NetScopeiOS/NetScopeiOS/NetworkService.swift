import Foundation
import CoreTelephony
import CoreLocation
import Network
import SystemConfiguration
import SystemConfiguration.CaptiveNetwork

/// 网络信息采集层。
///
/// 仅使用 Apple 公开 API。iOS 沙盒不提供 NR-ARFCN / Cell ID / 信号 dBm / 实时流量，
/// 因此这些项目在界面中明确标注为不可用，而不是给出伪数据。
@MainActor
final class NetworkService: ObservableObject {

    @Published var cellular = CellularSnapshot()
    @Published var wifi = WifiSnapshot()
    @Published var path = PathSnapshot()
    @Published var locationAuthorized = false
    @Published var lastUpdated: Date = Date()

    private let telephonyInfo = CTTelephonyNetworkInfo()
    private let pathMonitor = NWPathMonitor()
    private let locationManager = CLLocationManager()
    private var radioObserver: NSObjectProtocol?
    private var timer: Timer?

    init() {
        radioObserver = NotificationCenter.default.addObserver(
            forName: NSNotification.Name.CTServiceRadioAccessTechnologyDidChange,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            Task { @MainActor in self?.refresh() }
        }

        pathMonitor.pathUpdateHandler = { [weak self] newPath in
            Task { @MainActor in
                self?.apply(path: newPath)
                self?.refresh()
            }
        }
        pathMonitor.start(queue: DispatchQueue(label: "com.example.netscope.path"))

        locationManager.requestWhenInUseAuthorization()
        timer = Timer.scheduledTimer(withTimeInterval: 2.0, repeats: true) { [weak self] _ in
            Task { @MainActor in self?.refresh() }
        }
        refresh()
    }

    deinit {
        timer?.invalidate()
        pathMonitor.cancel()
        if let radioObserver { NotificationCenter.default.removeObserver(radioObserver) }
    }

    // MARK: - 刷新

    func refresh() {
        let status = locationManager.authorizationStatus
        locationAuthorized = (status == .authorizedWhenInUse || status == .authorizedAlways)
        readCellular()
        readWifi()
        lastUpdated = Date()
    }

    private func apply(path newPath: NWPath) {
        path.summary = pathDescription(of: newPath)
        path.isWifi = newPath.usesInterfaceType(.wifi)
        path.isCellular = newPath.usesInterfaceType(.cellular)
        path.isEthernet = newPath.usesInterfaceType(.wiredEthernet)
        path.isExpensive = newPath.isExpensive
        path.satisfiesConstrained = newPath.isConstrained
        path.status = pathStatusText(newPath.status)
    }

    private func pathDescription(of p: NWPath) -> String {
        if p.usesInterfaceType(.wifi) { return "Wi-Fi" }
        if p.usesInterfaceType(.cellular) { return "蜂窝数据" }
        if p.usesInterfaceType(.wiredEthernet) { return "有线以太网" }
        if p.usesInterfaceType(.other) { return "其他接口" }
        return p.status == .unsatisfied ? "无网络连接" : "未识别"
    }

    private func pathStatusText(_ s: NWPath.Status) -> String {
        switch s {
        case .satisfied: return "已连接"
        case .unsatisfied: return "未连接"
        case .requiresConnection: return "需要连接"
        @unknown default: return "未知"
        }
    }

    // MARK: - 蜂窝网络

    private func readCellular() {
        let radioTechs = telephonyInfo.serviceCurrentRadioAccessTechnology ?? [:]
        let carriers = telephonyInfo.serviceSubscriberCellularProviders ?? [:]

        var snapshot = CellularSnapshot()
        snapshot.serviceCount = radioTechs.count
        snapshot.registeredServices = radioTechs.keys.sorted()

        // 优先取第一个已注册服务的制式与运营商
        let preferredKey = radioTechs.keys.sorted().first ?? carriers.keys.sorted().first
        if let key = preferredKey {
            if let raw = radioTechs[key] {
                snapshot.radioTechnologyRaw = raw
                let described = describeRadioTechnology(raw)
                snapshot.radioTechnology = described.label
                snapshot.generation = described.generation
            }
            if let carrier = carriers[key] {
                snapshot.carrierName = carrier.carrierName ?? "—"
                snapshot.mcc = nonEmpty(carrier.mobileCountryCode)
                snapshot.mnc = nonEmpty(carrier.mobileNetworkCode)
                snapshot.isoCountry = nonEmpty(carrier.isoCountryCode)
            }
        }
        cellular = snapshot
    }

    /// CoreTelephony 返回的是字符串常量；映射为可读名称与代际。
    private func describeRadioTechnology(_ raw: String) -> (label: String, generation: String) {
        // NR 常量在 iOS 14.1+ 才真正可用；本工程部署目标 iOS 16，可直接引用。
        if raw == CTRadioAccessTechnologyNR {
            return ("5G NR（SA 独立组网）", "5G")
        }
        if raw == CTRadioAccessTechnologyNRNSA {
            return ("5G NR（NSA 非独立组网 / EN-DC）", "5G")
        }
        switch raw {
        case CTRadioAccessTechnologyLTE:
            return ("4G LTE", "4G")
        case CTRadioAccessTechnologyWCDMA,
             CTRadioAccessTechnologyHSDPA,
             CTRadioAccessTechnologyHSUPA:
            return ("3G WCDMA / HSPA", "3G")
        case CTRadioAccessTechnologyCDMA1x,
             CTRadioAccessTechnologyCDMAEVDORev0,
             CTRadioAccessTechnologyCDMAEVDORevA,
             CTRadioAccessTechnologyCDMAEVDORevB,
             CTRadioAccessTechnologyeHRPD:
            return ("3G CDMA2000 / EV-DO", "3G")
        case CTRadioAccessTechnologyEdge, CTRadioAccessTechnologyGPRS:
            return ("2G GSM", "2G")
        default:
            return (raw.isEmpty ? "—" : raw, "—")
        }
    }

    // MARK: - Wi-Fi

    private func readWifi() {
        var snapshot = WifiSnapshot()
        snapshot.connected = path.isWifi

        if path.isWifi {
            if locationAuthorized,
               let interfaces = CNCopySupportedInterfaces() as? [String] {
                for interface in interfaces {
                    guard let info = CNCopyCurrentNetworkInfo(interface as CFString) as? [String: Any],
                          let ssid = info[kCNNetworkInfoKeySSID as String] as? String,
                          !ssid.isEmpty else { continue }
                    snapshot.ssid = ssid
                    snapshot.bssid = nonEmpty(info[kCNNetworkInfoKeyBSSID as String] as? String)
                    snapshot.ssidPermissionGranted = true
                    break
                }
            }

            let addresses = ipv4Addresses(for: "en0")
            snapshot.ipAddress = addresses.ip ?? "—"
            snapshot.subnetMask = addresses.mask ?? "—"
        }

        wifi = snapshot
    }

    // MARK: - 工具

    private func nonEmpty(_ value: String?) -> String {
        guard let value, !value.isEmpty else { return "—" }
        return value
    }

    /// 通过 getifaddrs 读取 IPv4 地址与子网掩码（公开 POSIX API）。
    private func ipv4Addresses(for interfaceName: String) -> (ip: String?, mask: String?) {
        var addresses: UnsafeMutablePointer<ifaddrs>?
        guard getifaddrs(&addresses) == 0, let first = addresses else { return (nil, nil) }
        defer { freeifaddrs(addresses) }

        var ip: String?
        var mask: String?
        var current: UnsafeMutablePointer<ifaddrs>? = first

        while let node = current {
            let item = node.pointee
            let name = String(cString: item.ifa_name)

            if name == interfaceName {
                if let addr = item.ifa_addr, Int32(addr.pointee.sa_family) == AF_INET {
                    ip = numericHost(addr)
                }
                if let netmask = item.ifa_netmask, Int32(netmask.pointee.sa_family) == AF_INET {
                    mask = numericHost(netmask)
                }
            }
            current = item.ifa_next
        }
        return (ip, mask)
    }

    private func numericHost(_ address: UnsafePointer<sockaddr>) -> String? {
        var buffer = [CChar](repeating: 0, count: Int(NI_MAXHOST))
        let length = socklen_t(address.pointee.sa_len)
        let code = getnameinfo(address, length, &buffer, socklen_t(buffer.count), nil, 0, NI_NUMERICHOST)
        guard code == 0 else { return nil }
        return String(cString: buffer)
    }
}
