import SwiftUI

struct WifiView: View {
    @ObservedObject var service: NetworkService
    @State private var channelText = ""
    @State private var rssiText = ""
    @State private var channelItems: [ChannelItem] = []

    private let notes: [CapabilityNote] = [
        CapabilityNote(title: "当前 SSID / BSSID", detail: "需定位权限 + Access WiFi Information capability。", available: true),
        CapabilityNote(title: "IP 地址 / 子网掩码", detail: "通过 getifaddrs 读取 en0 接口。", available: true),
        CapabilityNote(title: "Wi-Fi 4/5/6/7 协商协议", detail: "公开 API 不提供。", available: false),
        CapabilityNote(title: "信道 / 频段 / 带宽", detail: "公开 API 不提供；可在下方手动录入信道强度图。", available: false),
        CapabilityNote(title: "协商速率 / RSSI", detail: "公开 API 不提供；可手动录入 RSSI 做三色分级。", available: false),
        CapabilityNote(title: "附近热点扫描", detail: "NEHotspotHelper 需向苹果申请特殊授权。", available: false),
    ]

    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                connectionCard
                if !service.locationAuthorized {
                    permissionCard
                }
                linkCard
                channelCard
                capabilityCard
            }
            .padding(16)
        }
        .background(Theme.background.ignoresSafeArea())
        .navigationTitle("Wi-Fi")
    }

    private var connectionCard: some View {
        SectionCard(title: "当前连接", icon: "network") {
            InfoRow(
                label: "状态",
                value: service.wifi.connected ? "已连接 Wi-Fi" : "未连接 Wi-Fi",
                valueColor: service.wifi.connected ? Theme.accent : Theme.textSecondary
            )
            InfoRow(label: "SSID", value: service.wifi.ssid, mono: true)
            InfoRow(label: "BSSID", value: service.wifi.bssid, mono: true)
            InfoRow(label: "IP 地址", value: service.wifi.ipAddress, mono: true)
            InfoRow(label: "子网掩码", value: service.wifi.subnetMask, mono: true)
            InfoRow(label: "数据路径", value: service.path.summary)
        }
    }

    private var permissionCard: some View {
        StatusBanner(
            text: "未获得定位权限，无法读取 SSID。请在 设置 → 隐私与安全性 → 定位服务 中为本 App 选择「使用 App 期间」，并确保工程已开启 Access WiFi Information capability。",
            tone: .warn
        )
    }

    private var linkCard: some View {
        SectionCard(title: "协议与链路", icon: "wifi") {
            StatusBanner(
                text: "iOS 不公开当前协商的 Wi-Fi 标准（802.11ax/be）、信道、频段、链路速率与信号强度。",
                tone: .warn
            )
            HStack(spacing: 0) {
                BigValue(label: "协商协议", value: "不可用", color: Theme.textSecondary)
                Divider().frame(height: 40).overlay(Theme.cardBorder)
                BigValue(label: "链路速率", value: "不可用", color: Theme.textSecondary)
                Divider().frame(height: 40).overlay(Theme.cardBorder)
                BigValue(label: "频段", value: "不可用", color: Theme.textSecondary)
            }
            Text("Android 与 HarmonyOS 版本可以读取这些字段；iOS 版本受系统沙盒限制，无法提供。")
                .font(.caption)
                .foregroundStyle(Theme.textSecondary)
        }
    }

    private var channelCard: some View {
        SectionCard(title: "Wi-Fi 信道强度图", icon: "chart.bar.xaxis") {
            Text("iOS 不公开扫描结果。手动录入信道与 RSSI 后，柱状图按绿强 / 黄中 / 红弱分级；描边柱为标注的当前信道。")
                .font(.caption)
                .foregroundStyle(Theme.textSecondary)

            ChannelStrengthChart(items: channelItems)

            HStack(spacing: 10) {
                TextField("信道", text: $channelText)
                    .keyboardType(.numberPad)
                    .textFieldStyle(.roundedBorder)
                TextField("RSSI dBm", text: $rssiText)
                    .keyboardType(.numbersAndPunctuation)
                    .textFieldStyle(.roundedBorder)
                Button("添加") { addChannel() }
                    .foregroundStyle(Theme.accent)
            }

            HStack {
                Button("清除") { channelItems.removeAll() }
                    .foregroundStyle(Theme.textSecondary)
                Spacer()
                SignalLegend()
            }
            Text("Wi-Fi RSSI：≥ -60 强，-60 ~ -70 中，< -70 弱（dBm）。")
                .font(.caption2)
                .foregroundStyle(Theme.textSecondary)
        }
    }

    private func addChannel() {
        guard let channel = Int(channelText), let rssi = Int(rssiText),
              channel > 0, rssi < 0 else { return }
        let isCurrent = channelItems.isEmpty
        channelItems.removeAll { $0.channel == channel }
        channelItems.append(ChannelItem(channel: channel, rssi: rssi, current: isCurrent))
        channelText = ""
        rssiText = ""
    }

    private var capabilityCard: some View {
        SectionCard(title: "iOS 能力边界", icon: "shield.lefthalf.filled") {
            ForEach(notes) { note in
                CapabilityRow(note: note)
            }
        }
    }
}
