import SwiftUI
import UniformTypeIdentifiers

struct SpeedTestView: View {
    @ObservedObject var service: NetworkService
    @State private var config = SpeedConfig()
    @State private var result = SpeedResult()
    @State private var trend: [TrendPoint] = []
    @State private var confText = SpeedConfig.toConf(SpeedConfig())
    @State private var confError = ""
    @State private var configTab = 0
    @State private var showServer = false
    @State private var showFilePicker = false
    @State private var customSeconds = ""
    @State private var customMb = ""
    @State private var tester: SpeedTester?

    private var running: Bool {
        result.phase == .download || result.phase == .upload
    }

    private var liveDown: Double {
        running ? result.downMbps : (trend.last?.downMbps ?? 0)
    }

    private var liveUp: Double {
        running ? result.upMbps : (trend.last?.upMbps ?? 0)
    }

    private var peak: Double {
        max(10, trend.map { max($0.downMbps, $0.upMbps) }.max() ?? 10) * 1.15
    }

    private var link: LinkSnapshot {
        var info = LinkSnapshot()
        let addresses = localIPAddresses()
        info.ipv4 = addresses.ipv4
        info.ipv6 = addresses.ipv6
        if service.path.isWifi {
            info.transport = "Wi-Fi"
            info.detail = [service.wifi.ssid != "—" ? service.wifi.ssid : "",
                           "协商速率：系统未开放"].filter { !$0.isEmpty }.joined(separator: " · ")
        } else if service.path.isCellular {
            info.transport = "蜂窝移动数据"
            info.detail = [service.cellular.carrierName, service.cellular.radioTechnology]
                .filter { $0 != "—" }.joined(separator: " · ")
        } else if service.path.isEthernet {
            info.transport = "以太网 / USB 共享"
            info.detail = "USB 2.0 · 480 Mbps（总线规格）"
        } else {
            info.transport = service.path.summary
            info.detail = "—"
        }
        return info
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 12) {
                heroCard
                trendCard
                environmentCard
                settingsCard
            }
            .padding(16)
        }
        .background(Theme.background.ignoresSafeArea())
        .navigationTitle("测速")
        .fileImporter(
            isPresented: $showFilePicker,
            allowedContentTypes: [.plainText, .data],
            allowsMultipleSelection: false
        ) { outcome in
            if case .success(let urls) = outcome, let url = urls.first,
               let text = try? String(contentsOf: url, encoding: .utf8) {
                confText = text
                applyConf(text)
            }
        }
    }

    private var heroCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text(link.transport)
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(Theme.accentBlue)
                    .padding(.horizontal, 8).padding(.vertical, 4)
                    .background(Theme.accentBlue.opacity(0.14), in: RoundedRectangle(cornerRadius: 6))
                Spacer()
                Text(phaseText)
                    .font(.caption)
                    .foregroundStyle(result.phase == .error ? .red : Theme.accent)
            }
            HStack {
                speedTile("实时下行", liveDown, color: Theme.accentBlue)
                speedTile("实时上行", liveUp, color: Theme.accent)
            }
            infoRow("本次流量", String(format: "%.1f MB", Double(result.downBytes + result.upBytes) / 1_000_000))
            infoRow("已用时长", String(format: "%.1f s", result.elapsedSec))
            infoRow("测速上限", limitText)
            if !result.error.isEmpty {
                Text(result.error).font(.caption).foregroundStyle(.red)
            }
            Button(running ? "停止测速" : "开始测速") {
                if running { stopTest() } else { startTest() }
            }
            .frame(maxWidth: .infinity, minHeight: 42)
            .background(running ? Color.red : Theme.accentBlue, in: RoundedRectangle(cornerRadius: 10))
            .foregroundStyle(.white)
            .font(.subheadline.weight(.semibold))
        }
        .cardStyle()
    }

    private func speedTile(_ title: String, _ value: Double, color: Color) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(title).font(.caption).foregroundStyle(Theme.textSecondary)
            HStack(alignment: .bottom, spacing: 4) {
                Text(String(format: "%.1f", value))
                    .font(.system(size: 28, weight: .bold, design: .rounded))
                    .foregroundStyle(color)
                Text("Mbps").font(.caption2).foregroundStyle(Theme.textSecondary)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(10)
        .background(Theme.cardBorder.opacity(0.35), in: RoundedRectangle(cornerRadius: 10))
    }

    private var trendCard: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("近 30 秒趋势").font(.subheadline.weight(.semibold))
                Spacer()
                Text("下行").font(.caption2).foregroundStyle(Theme.accentBlue)
                Text("上行").font(.caption2).foregroundStyle(Theme.accent)
            }
            HStack(alignment: .bottom, spacing: 3) {
                ForEach(trend) { point in
                    HStack(alignment: .bottom, spacing: 2) {
                        RoundedRectangle(cornerRadius: 2)
                            .fill(Theme.accentBlue)
                            .frame(width: 5, height: max(2, point.downMbps / peak * 70))
                        RoundedRectangle(cornerRadius: 2)
                            .fill(Theme.accent)
                            .frame(width: 5, height: max(2, point.upMbps / peak * 70))
                    }
                }
            }
            .frame(maxWidth: .infinity, minHeight: 78, alignment: .bottom)
            HStack {
                Text("-30s").font(.caption2).foregroundStyle(Theme.textSecondary)
                Spacer()
                Text(String(format: "峰值 %.1f Mbps", peak)).font(.caption2).foregroundStyle(Theme.textSecondary)
                Spacer()
                Text("现在").font(.caption2).foregroundStyle(Theme.textSecondary)
            }
        }
        .cardStyle()
    }

    private var environmentCard: some View {
        VStack(spacing: 0) {
            Text("网络环境").font(.subheadline.weight(.semibold)).frame(maxWidth: .infinity, alignment: .leading)
            Divider().background(Theme.cardBorder).padding(.vertical, 8)
            infoRow("连接方式", link.transport)
            infoRow("链路标注", link.detail)
            infoRow("IPv4", link.ipv4.joined(separator: ", "))
            infoRow("IPv6", link.ipv6.joined(separator: ", "))
            if service.path.isWifi {
                infoRow("Wi-Fi 名称", service.wifi.ssid)
                infoRow("协商速率", "系统未开放")
            }
            if service.path.isCellular {
                infoRow("运营商", service.cellular.carrierName)
                infoRow("网络制式", service.cellular.radioTechnology)
                infoRow("网络频段", "系统未开放")
            }
        }
        .cardStyle()
    }

    private var settingsCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 8) {
                tabButton("参数", selected: configTab == 0) { configTab = 0 }
                tabButton("CONF", selected: configTab == 1) { configTab = 1 }
            }
            if configTab == 0 {
                Text("测速时长").font(.caption).foregroundStyle(Theme.textSecondary)
                chipRow(["不限", "10s", "30s", "60s"], selected: durationLabel) { label in
                    let seconds = ["不限": 0, "10s": 10, "30s": 30, "60s": 60][label] ?? 15
                    update(config.durationSec == seconds ? config : config.withDuration(seconds))
                }
                Text("流量上限").font(.caption).foregroundStyle(Theme.textSecondary)
                chipRow(["不限", "50MB", "100MB", "500MB"], selected: limitLabel) { label in
                    let mb = ["不限": 0, "50MB": 50, "100MB": 100, "500MB": 500][label] ?? 200
                    update(config.limitMb == mb ? config : config.withLimit(mb))
                }
                Text("测速方向").font(.caption).foregroundStyle(Theme.textSecondary)
                chipRow(["双向", "下载", "上传"], selected: modeLabel) { label in
                    let mode = ["双向": "both", "下载": "download", "上传": "upload"][label] ?? "both"
                    update(config.withMode(mode))
                }
                Button(showServer ? "收起测速地址" : "自定义测速地址") {
                    showServer.toggle()
                }
                .font(.caption).foregroundStyle(Theme.accentBlue)
                if showServer {
                    TextField("下载地址", text: Binding(
                        get: { config.downloadUrl },
                        set: { update(config.withDownloadUrl($0)) }
                    ))
                    .textFieldStyle(.roundedBorder).font(.caption)
                    TextField("上传地址", text: Binding(
                        get: { config.uploadUrl },
                        set: { update(config.withUploadUrl($0)) }
                    ))
                    .textFieldStyle(.roundedBorder).font(.caption)
                }
            } else {
                TextEditor(text: $confText)
                    .font(.system(size: 12, design: .monospaced))
                    .frame(minHeight: 160)
                    .padding(6)
                    .background(Theme.background, in: RoundedRectangle(cornerRadius: 8))
                if !confError.isEmpty {
                    Text(confError).font(.caption).foregroundStyle(.red)
                }
                HStack {
                    Button("导入 .conf") { showFilePicker = true }
                        .font(.caption.weight(.medium))
                        .frame(maxWidth: .infinity, minHeight: 36)
                        .background(Theme.cardBorder, in: RoundedRectangle(cornerRadius: 8))
                        .foregroundStyle(Theme.text)
                    Button("应用 CONF") { applyConf(confText) }
                        .font(.caption.weight(.semibold))
                        .frame(maxWidth: .infinity, minHeight: 36)
                        .background(Theme.accentBlue, in: RoundedRectangle(cornerRadius: 8))
                        .foregroundStyle(.white)
                }
                Button("恢复默认配置") {
                    update(SpeedConfig())
                }
                .font(.caption).foregroundStyle(Theme.accentBlue)
            }
        }
        .cardStyle()
    }

    private func tabButton(_ title: String, selected: Bool, action: @escaping () -> Void) -> some View {
        Text(title)
            .font(.subheadline.weight(selected ? .semibold : .regular))
            .foregroundStyle(selected ? Theme.accentBlue : Theme.textSecondary)
            .frame(maxWidth: .infinity, minHeight: 32)
            .background((selected ? Theme.accentBlue.opacity(0.16) : Theme.cardBorder.opacity(0.5)),
                        in: RoundedRectangle(cornerRadius: 8))
            .onTapGesture(perform: action)
    }

    private func chipRow(_ options: [String], selected: String, onSelect: @escaping (String) -> Void) -> some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 6) {
                ForEach(options, id: \.self) { option in
                    Button(option) { onSelect(option) }
                        .font(.caption)
                        .padding(.horizontal, 10).padding(.vertical, 6)
                        .background(option == selected ? Theme.accentBlue.opacity(0.16) : Theme.cardBorder.opacity(0.5),
                                    in: RoundedRectangle(cornerRadius: 8))
                        .foregroundStyle(option == selected ? Theme.accentBlue : Theme.textSecondary)
                }
            }
        }
    }

    private func infoRow(_ label: String, _ value: String) -> some View {
        HStack {
            Text(label).font(.subheadline).foregroundStyle(Theme.textSecondary)
            Spacer()
            Text(value.isEmpty ? "—" : value)
                .font(.subheadline.weight(.medium))
                .foregroundStyle(Theme.text)
                .multilineTextAlignment(.trailing)
                .lineLimit(2)
        }
        .padding(.vertical, 5)
    }

    private var durationLabel: String {
        [0: "不限", 10: "10s", 30: "30s", 60: "60s"][config.durationSec] ?? "自定义"
    }

    private var limitLabel: String {
        [0: "不限", 50: "50MB", 100: "100MB", 500: "500MB"][config.limitMb] ?? "自定义"
    }

    private var modeLabel: String {
        ["download": "下载", "upload": "上传"][config.mode] ?? "双向"
    }

    private var phaseText: String {
        switch result.phase {
        case .download: return "下载测速中"
        case .upload: return "上传测速中"
        case .finished: return "已完成"
        case .stopped: return "已停止"
        case .error: return "失败"
        case .idle: return config.unlimited ? "无限制流量" : "已设置上限"
        }
    }

    private var limitText: String {
        var parts: [String] = []
        if config.durationSec > 0 { parts.append("\(config.durationSec) 秒") }
        if config.limitMb > 0 { parts.append("\(config.limitMb) MB") }
        return parts.isEmpty ? "无限制" : parts.joined(separator: " · ")
    }

    private func update(_ next: SpeedConfig) {
        stopTest()
        config = next
        confText = SpeedConfig.toConf(next)
        confError = ""
    }

    private func applyConf(_ text: String) {
        let parsed = SpeedConfig.parse(text)
        if parsed.errors.isEmpty {
            update(parsed)
        } else {
            confError = parsed.errors.joined(separator: "\n")
        }
    }

    private func startTest() {
        stopTest()
        trend = []
        result = SpeedResult(phase: .download)
        let tester = SpeedTester(
            config: config,
            onState: { state in self.result = state },
            onSample: { down, up in
                let next = self.trend + [TrendPoint(downMbps: down, upMbps: up)]
                self.trend = Array(next.suffix(30))
            }
        )
        self.tester = tester
        tester.start()
    }

    private func stopTest() {
        tester?.stop()
        tester = nil
    }
}

private extension View {
    func cardStyle() -> some View {
        self.padding(14)
            .background(Theme.card, in: RoundedRectangle(cornerRadius: 14))
            .overlay(RoundedRectangle(cornerRadius: 14).stroke(Theme.cardBorder, lineWidth: 1))
    }
}

private extension SpeedConfig {
    func withDuration(_ seconds: Int) -> SpeedConfig {
        var next = self; next.durationSec = seconds; return next
    }
    func withLimit(_ mb: Int) -> SpeedConfig {
        var next = self; next.limitMb = mb; return next
    }
    func withMode(_ mode: String) -> SpeedConfig {
        var next = self; next.mode = mode; return next
    }
    func withDownloadUrl(_ url: String) -> SpeedConfig {
        var next = self; next.downloadUrl = url; return next
    }
    func withUploadUrl(_ url: String) -> SpeedConfig {
        var next = self; next.uploadUrl = url; return next
    }
}
