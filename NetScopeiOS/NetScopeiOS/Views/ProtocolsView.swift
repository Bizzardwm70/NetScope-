import SwiftUI

struct ProtocolsView: View {
    @ObservedObject var service: NetworkService

    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                currentCard
                nrCard
                lteCard
                threeGCard
                evolutionCard
                platformCard
            }
            .padding(16)
        }
        .background(Theme.background.ignoresSafeArea())
        .navigationTitle("通信协议")
    }

    private var currentCard: some View {
        SectionCard(title: "当前识别", icon: "waveform") {
            HStack(spacing: 0) {
                BigValue(label: "代际", value: service.cellular.generation)
                Divider().frame(height: 40).overlay(Theme.cardBorder)
                BigValue(label: "数据路径", value: service.path.summary)
            }
            InfoRow(label: "制式", value: service.cellular.radioTechnology)
            InfoRow(
                label: "原始标识",
                value: service.cellular.radioTechnologyRaw.isEmpty ? "—" : service.cellular.radioTechnologyRaw,
                mono: true
            )
            Text("制式来自 CoreTelephony，注册网络变化时会实时刷新。")
                .font(.caption)
                .foregroundStyle(Theme.textSecondary)
        }
    }

    private var nrCard: some View {
        SectionCard(title: "5G NR", icon: "5g") {
            ProtocolArticle(title: "NR 独立组网（SA）", subtitle: "CTRadioAccessTechnologyNR", points: [
                "核心网与无线接入均为 5G 原生，控制面直接锚定 gNB。",
                "支持 eMBB / URLLC / mMTC 三类场景切片。",
                "典型频段：Sub-6G n1/n3/n28/n41/n78/n79，毫米波 n257–n261。",
                "下行可采用 256QAM、载波聚合与大规模 MIMO。",
            ])
            Divider().background(Theme.cardBorder)
            ProtocolArticle(title: "NR 非独立组网（NSA / EN-DC）", subtitle: "CTRadioAccessTechnologyNRNSA", points: [
                "以 4G LTE eNB 作为控制面锚点，5G gNB 仅作容量补充。",
                "双连接 EN-DC 下 LTE 与 NR 同时传输，覆盖依赖 4G 锚点。",
                "iOS 可识别 NSA 状态，但不暴露 NR 辅载波频段与 ARFCN。",
            ])
        }
    }

    private var lteCard: some View {
        SectionCard(title: "4G LTE", icon: "4g") {
            ProtocolArticle(title: "LTE / LTE-Advanced", subtitle: "CTRadioAccessTechnologyLTE", points: [
                "全 IP 分组域，OFDM 下行 + SC-FDMA 上行。",
                "支持载波聚合、MIMO、256QAM，下行理论速率可达数百 Mbps。",
                "常用 FDD/TDD 频段：B1/B3/B5/B7/B8/B20/B28/B38/B39/B40/B41。",
                "VoLTE 承载语音，CSFB 为早期回落方案。",
            ])
        }
    }

    private var threeGCard: some View {
        SectionCard(title: "3G", icon: "3g") {
            ProtocolArticle(title: "WCDMA / HSPA", subtitle: "Broadband CDMA", points: [
                "UMTS 空中接口，直扩 CDMA，5 MHz 载波带宽。",
                "HSDPA / HSUPA 增强下行与上行，HSPA+ 可达 42 Mbps 下行。",
                "常见频段 B1(2100) / B5(850) / B8(900)。",
            ])
            Divider().background(Theme.cardBorder)
            ProtocolArticle(title: "CDMA2000 / EV-DO", subtitle: "3GPP2", points: [
                "1x 承载语音，EV-DO Rev.A/B 承载高速数据。",
                "北美与部分亚洲运营商使用，中国联通曾用于 3G。",
            ])
        }
    }

    private var evolutionCard: some View {
        SectionCard(title: "代际演进", icon: "arrow.forward") {
            VStack(alignment: .leading, spacing: 10) {
                evolutionRow(era: "1G", text: "模拟蜂窝，仅语音")
                evolutionRow(era: "2G", text: "GSM / CDMA，数字语音与短信")
                evolutionRow(era: "3G", text: "WCDMA / CDMA2000，移动数据起步")
                evolutionRow(era: "4G", text: "LTE，全 IP 宽带数据")
                evolutionRow(era: "5G", text: "NR，高速率 / 低时延 / 海量连接")
            }
        }
    }

    private func evolutionRow(era: String, text: String) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 12) {
            Text(era)
                .font(.system(.subheadline, design: .monospaced, weight: .semibold))
                .foregroundStyle(Theme.accent)
                .frame(width: 32, alignment: .leading)
            Text(text)
                .font(.subheadline)
                .foregroundStyle(Theme.text)
        }
    }

    private var platformCard: some View {
        SectionCard(title: "三平台能力对比", icon: "square.stack.3d.up") {
            InfoRow(label: "Android", value: "制式 / 频段 / ARFCN / 速率：完整", valueColor: Theme.accent)
            InfoRow(label: "HarmonyOS NEXT", value: "制式 / NSA 状态 / WiFi 类别：较完整", valueColor: Theme.accent)
            InfoRow(label: "iOS", value: "制式 / 运营商 / SSID / IP：受限", valueColor: Theme.warning)
            Text("差异来自系统公开 API 的开放程度，非应用实现取舍。")
                .font(.caption)
                .foregroundStyle(Theme.textSecondary)
        }
    }
}
