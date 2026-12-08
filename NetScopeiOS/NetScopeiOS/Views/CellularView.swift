import SwiftUI

struct CellularView: View {
    @ObservedObject var service: NetworkService
    @State private var arfcnText = ""
    @State private var rsrpText = ""
    @State private var rsrqText = ""
    @State private var sinrText = ""

    private var parsedArfcn: Int? {
        let cleaned = arfcnText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !cleaned.isEmpty else { return nil }
        return Int(cleaned)
    }

    private var frequency: Double? {
        guard let n = parsedArfcn else { return nil }
        return nrArfcnToFrequencyMhz(n)
    }

    private var band: NrBandDef? {
        guard let n = parsedArfcn else { return nil }
        return nrArfcnToBand(n)
    }

    private let notes: [CapabilityNote] = [
        CapabilityNote(title: "网络制式", detail: "CoreTelephony 可读取，支持区分 5G SA / NSA。", available: true),
        CapabilityNote(title: "运营商 / PLMN", detail: "可读取运营商名称、MCC、MNC 与国家码。", available: true),
        CapabilityNote(title: "NR-ARFCN / 频段号", detail: "公开 API 不提供，本页支持手动输入推算。", available: false),
        CapabilityNote(title: "RSRP / RSRQ / SINR", detail: "公开 API 不提供原始测量值；本页支持手动输入并按三色阈值分级。", available: false),
        CapabilityNote(title: "实时上下行速率", detail: "iOS 无系统级流量计数接口。", available: false),
        CapabilityNote(title: "小区 ID / 载波聚合", detail: "公开 API 不提供。", available: false),
    ]

    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                connectionCard
                carrierCard
                signalCard
                throughputCard
                arfcnCard
                capabilityCard
            }
            .padding(16)
        }
        .background(Theme.background.ignoresSafeArea())
        .navigationTitle("蜂窝网络")
    }

    private var connectionCard: some View {
        SectionCard(title: "当前连接", icon: "antenna.radiowaves.left.and.right") {
            HStack(spacing: 0) {
                BigValue(label: "代际", value: service.cellular.generation)
                Divider().frame(height: 40).overlay(Theme.cardBorder)
                BigValue(label: "数据路径", value: service.path.summary)
                Divider().frame(height: 40).overlay(Theme.cardBorder)
                BigValue(label: "注册服务", value: "\(service.cellular.serviceCount)")
            }
            Divider().background(Theme.cardBorder)
            InfoRow(label: "网络制式", value: service.cellular.radioTechnology)
            InfoRow(
                label: "原始标识",
                value: service.cellular.radioTechnologyRaw.isEmpty ? "—" : service.cellular.radioTechnologyRaw,
                mono: true
            )
            InfoRow(label: "连接状态", value: service.path.status)
        }
    }

    private var carrierCard: some View {
        SectionCard(title: "运营商信息", icon: "simcard") {
            InfoRow(label: "运营商", value: service.cellular.carrierName)
            InfoRow(label: "MCC", value: service.cellular.mcc, mono: true)
            InfoRow(label: "MNC", value: service.cellular.mnc, mono: true)
            InfoRow(label: "国家码", value: service.cellular.isoCountry, mono: true)
        }
    }

    private var signalCard: some View {
        SectionCard(title: "信号参数三色评估", icon: "barometer") {
            Text("iOS 不提供信号原始测量值。输入数值后按绿强 / 黄中 / 红弱实时分级。")
                .font(.caption)
                .foregroundStyle(Theme.textSecondary)

            SignalInputRow(label: "RSRP", unit: "dBm", text: $rsrpText,
                           grade: SignalGrades.rsrp(Int(rsrpText)))
            SignalInputRow(label: "RSRQ", unit: "dB", text: $rsrqText,
                           grade: SignalGrades.rsrq(Int(rsrqText)))
            SignalInputRow(label: "SINR", unit: "dB", text: $sinrText,
                           grade: SignalGrades.sinr(Int(sinrText)))

            Divider().background(Theme.cardBorder)
            SignalLegend()
            Text("RSRP ≥ -90 / < -105 dBm　RSRQ ≥ -10 / < -17 dB　SINR ≥ 13 / < 0 dB")
                .font(.caption2)
                .foregroundStyle(Theme.textSecondary)
        }
    }

    private var throughputCard: some View {
        SectionCard(title: "实时速率", icon: "arrow.up.arrow.down") {
            StatusBanner(
                text: "iOS 不向第三方 App 开放系统级流量计数，无法读取实时上下行速率。",
                tone: .warn
            )
            HStack(spacing: 0) {
                BigValue(label: "下行", value: "不可用", color: Theme.textSecondary)
                Divider().frame(height: 40).overlay(Theme.cardBorder)
                BigValue(label: "上行", value: "不可用", color: Theme.textSecondary)
            }
            Text("如需测速，请使用系统网络工具或自行接入测速服务；本 App 不联网、不上传数据。")
                .font(.caption)
                .foregroundStyle(Theme.textSecondary)
        }
    }

    private var arfcnCard: some View {
        SectionCard(title: "NR 频段推算", icon: "waveform.path.ecg") {
            Text("iOS 不提供当前 NR-ARFCN。输入 ARFCN 后按 3GPP TS 38.104 频率栅格本地推算频段。")
                .font(.caption)
                .foregroundStyle(Theme.textSecondary)

            HStack {
                TextField("例如 627264（n78）", text: $arfcnText)
                    .keyboardType(.numberPad)
                    .textFieldStyle(.roundedBorder)
                    .foregroundStyle(Theme.text)
                if !arfcnText.isEmpty {
                    Button("清除") { arfcnText = "" }
                        .foregroundStyle(Theme.accent)
                }
            }

            if let f = frequency {
                InfoRow(label: "下行中心频率", value: formatMhz(f), mono: true)
                if let b = band {
                    InfoRow(label: "推算频段", value: "n\(b.number)", mono: true, valueColor: Theme.accent)
                    InfoRow(label: "频率范围", value: "\(b.dlStartMhz)–\(b.dlEndMhz) MHz", mono: true)
                    InfoRow(label: "双工方式", value: b.duplex, mono: true)
                } else {
                    StatusBanner(text: "该频率不在内置常用 NR 频段表内。", tone: .warn)
                }
            } else if !arfcnText.isEmpty {
                StatusBanner(text: "ARFCN 无效，有效范围 0–2099999。", tone: .warn)
            }
        }
    }

    private var capabilityCard: some View {
        SectionCard(title: "iOS 能力边界", icon: "shield.lefthalf.filled") {
            ForEach(notes) { note in
                CapabilityRow(note: note)
            }
        }
    }
}
