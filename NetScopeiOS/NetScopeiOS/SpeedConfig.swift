import Foundation
import SystemConfiguration

let defaultDownloadURL = "https://speed.cloudflare.com/__down?bytes=100000000"
let defaultUploadURL = "https://speed.cloudflare.com/__up"

struct SpeedConfig {
    var durationSec: Int = 0
    var limitMb: Int = 0
    var mode: String = "both"
    var connections: Int = 1
    var downloadUrl: String = defaultDownloadURL
    var uploadUrl: String = defaultUploadURL
    var errors: [String] = []

    var unlimited: Bool { durationSec <= 0 && limitMb <= 0 }
    var limitBytes: Int64 { Int64(limitMb) * 1024 * 1024 }

    static func toConf(_ config: SpeedConfig) -> String {
        """
        # NetScope 测速配置
        # seconds=0 / limit_mb=0 表示无限制
        seconds=\(config.durationSec)
        limit_mb=\(config.limitMb)
        mode=\(config.mode)
        connections=\(config.connections)
        download_url=\(config.downloadUrl)
        upload_url=\(config.uploadUrl)
        """
    }

    static func parse(_ text: String) -> SpeedConfig {
        var config = SpeedConfig()
        var values: [String: String] = [:]
        let lines = text.components(separatedBy: .newlines)
        for (index, raw) in lines.enumerated() {
            var line = raw.components(separatedBy: "#").first ?? raw
            line = line.components(separatedBy: ";").first ?? line
            line = line.trimmingCharacters(in: .whitespacesAndNewlines)
            if line.isEmpty || line.hasPrefix("[") { continue }
            guard let pos = line.firstIndex(where: { $0 == "=" || $0 == ":" }) else {
                config.errors.append("第 \(index + 1) 行格式错误：\(line)")
                continue
            }
            let key = String(line[..<pos]).lowercased()
                .replacingOccurrences(of: " ", with: "")
                .replacingOccurrences(of: "_", with: "")
                .replacingOccurrences(of: "-", with: "")
            let value = String(line[line.index(after: pos)...])
                .trimmingCharacters(in: .whitespacesAndNewlines)
                .trimmingCharacters(in: CharacterSet(charactersIn: "\"'"))
            values[key] = value
        }

        func intValue(_ keys: [String]) -> Int? {
            for key in keys {
                guard let raw = values[key] else { continue }
                guard let n = Int(raw), n >= 0 else {
                    config.errors.append("\(key) 需要非负整数：\(raw)")
                    return nil
                }
                return n
            }
            return nil
        }

        config.durationSec = intValue(["seconds", "duration", "durationsec", "time", "testseconds"]) ?? 0
        config.limitMb = intValue(["limitmb", "datalimitmb", "maxmb", "trafficlimitmb", "mb"]) ?? 0
        if let unlimited = values["unlimited"]?.lowercased(), ["true", "1", "yes", "on"].contains(unlimited) {
            config.durationSec = 0
            config.limitMb = 0
        }
        if config.durationSec > 600 {
            config.durationSec = 600
            config.errors.append("测速时长上限 600 秒")
        }
        if config.limitMb > 100000 {
            config.limitMb = 100000
            config.errors.append("流量上限 100000 MB")
        }

        let mode = (values["mode"] ?? values["testmode"] ?? "both").lowercased()
        if ["download", "upload", "both"].contains(mode) {
            config.mode = mode
        } else {
            config.errors.append("mode 应为 download / upload / both")
        }
        config.connections = intValue(["connections", "threads", "concurrency"]) ?? 1
        if !(1...4).contains(config.connections) {
            config.errors.append("connections 范围 1~4")
            config.connections = 1
        }

        let base = (values["server"] ?? values["url"] ?? "").replacingOccurrences(of: "/+$", with: "", options: .regularExpression)
        config.downloadUrl = values["downloadurl"] ?? values["downurl"] ??
            (base.isEmpty ? defaultDownloadURL : base + "/__down?bytes=100000000")
        config.uploadUrl = values["uploadurl"] ?? values["upurl"] ??
            (base.isEmpty ? defaultUploadURL : base + "/__up")
        if !config.downloadUrl.hasPrefix("http://") && !config.downloadUrl.hasPrefix("https://") {
            config.errors.append("download_url 需以 http(s):// 开头")
            config.downloadUrl = defaultDownloadURL
        }
        if !config.uploadUrl.hasPrefix("http://") && !config.uploadUrl.hasPrefix("https://") {
            config.errors.append("upload_url 需以 http(s):// 开头")
            config.uploadUrl = defaultUploadURL
        }
        return config
    }
}

enum SpeedPhase: String {
    case idle, download, upload, finished, stopped, error
}

struct SpeedResult {
    var phase: SpeedPhase = .idle
    var downMbps: Double = 0
    var upMbps: Double = 0
    var downBytes: Int64 = 0
    var upBytes: Int64 = 0
    var elapsedSec: Double = 0
    var error: String = ""
}

struct TrendPoint: Identifiable {
    let id = UUID()
    let downMbps: Double
    let upMbps: Double
}

struct LinkSnapshot {
    var transport: String = "—"
    var detail: String = "—"
    var ipv4: [String] = []
    var ipv6: [String] = []
}

/// 通过 getifaddrs 获取本机全部接口的 IPv4 / IPv6 地址（公开 POSIX API）
func localIPAddresses() -> (ipv4: [String], ipv6: [String]) {
    var addresses: UnsafeMutablePointer<ifaddrs>?
    guard getifaddrs(&addresses) == 0, let first = addresses else { return ([], []) }
    defer { freeifaddrs(addresses) }

    var ipv4: [String] = []
    var ipv6: [String] = []
    var node: UnsafeMutablePointer<ifaddrs>? = first
    while let current = node {
        let item = current.pointee
        let name = String(cString: item.ifa_name)
        if name != "lo0", let addr = item.ifa_addr {
            let family = Int32(addr.pointee.sa_family)
            if family == AF_INET || family == AF_INET6 {
                var buffer = [CChar](repeating: 0, count: Int(NI_MAXHOST))
                let code = getnameinfo(addr, socklen_t(addr.pointee.sa_len), &buffer, socklen_t(buffer.count), nil, 0, NI_NUMERICHOST)
                if code == 0 {
                    let host = String(cString: buffer)
                    if family == AF_INET {
                        if !ipv4.contains(host) { ipv4.append(host) }
                    } else if !host.hasPrefix("fe80:") && !ipv6.contains(host) {
                        ipv6.append(host)
                    }
                }
            }
        }
        node = item.ifa_next
    }
    return (ipv4, ipv6)
}
