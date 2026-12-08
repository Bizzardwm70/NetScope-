import SwiftUI

// MARK: - 主题

enum Theme {
    static let background = Color(hex: "0B0F19")
    static let card = Color(hex: "151B2B")
    static let cardBorder = Color(hex: "253049")
    static let accent = Color(hex: "00E5A0")
    static let accentBlue = Color(hex: "4A9EFF")
    static let warning = Color(hex: "FFB347")
    static let text = Color(hex: "E6EDF7")
    static let textSecondary = Color(hex: "8B97AD")
}

extension Color {
    init(hex: String) {
        let cleaned = hex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
        var value: UInt64 = 0
        Scanner(string: cleaned).scanHexInt64(&value)
        let a, r, g, b: UInt64
        switch cleaned.count {
        case 3:
            (a, r, g, b) = (255, (value >> 8) * 17, (value >> 4 & 0xF) * 17, (value & 0xF) * 17)
        case 6:
            (a, r, g, b) = (255, value >> 16, value >> 8 & 0xFF, value & 0xFF)
        case 8:
            (a, r, g, b) = (value >> 24, value >> 16 & 0xFF, value >> 8 & 0xFF, value & 0xFF)
        default:
            (a, r, g, b) = (255, 0, 0, 0)
        }
        self.init(
            .sRGB,
            red: Double(r) / 255,
            green: Double(g) / 255,
            blue: Double(b) / 255,
            opacity: Double(a) / 255
        )
    }
}

// MARK: - 通用组件

struct SectionCard<Content: View>: View {
    let title: String
    let icon: String
    let content: Content

    init(title: String, icon: String, @ViewBuilder content: () -> Content) {
        self.title = title
        self.icon = icon
        self.content = content()
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Label(title, systemImage: icon)
                .font(.headline)
                .foregroundStyle(Theme.accent)
            content
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Theme.card)
        .overlay(
            RoundedRectangle(cornerRadius: 16)
                .stroke(Theme.cardBorder, lineWidth: 1)
        )
        .clipShape(RoundedRectangle(cornerRadius: 16))
    }
}

struct InfoRow: View {
    let label: String
    let value: String
    var mono: Bool = false
    var valueColor: Color = Theme.text

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            Text(label)
                .foregroundStyle(Theme.textSecondary)
                .fixedSize(horizontal: true, vertical: false)
            Spacer(minLength: 8)
            Text(value)
                .font(mono ? .system(.body, design: .monospaced) : .body)
                .foregroundStyle(valueColor)
                .multilineTextAlignment(.trailing)
                .textSelection(.enabled)
        }
        .font(.body)
        .padding(.vertical, 3)
    }
}

struct BigValue: View {
    let label: String
    let value: String
    var color: Color = Theme.accent

    var body: some View {
        VStack(spacing: 4) {
            Text(value)
                .font(.system(.title2, design: .monospaced, weight: .semibold))
                .foregroundStyle(color)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
            Text(label)
                .font(.caption)
                .foregroundStyle(Theme.textSecondary)
        }
        .frame(maxWidth: .infinity)
    }
}

struct StatusBanner: View {
    let text: String
    let tone: Tone

    enum Tone {
        case info, warn, good

        var color: Color {
            switch self {
            case .info: return Theme.accentBlue
            case .warn: return Theme.warning
            case .good: return Theme.accent
            }
        }

        var symbol: String {
            switch self {
            case .info: return "info.circle"
            case .warn: return "exclamationmark.triangle"
            case .good: return "checkmark.circle"
            }
        }
    }

    var body: some View {
        Label(text, systemImage: tone.symbol)
            .font(.footnote)
            .foregroundStyle(tone.color)
            .padding(10)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(tone.color.opacity(0.09))
            .clipShape(RoundedRectangle(cornerRadius: 10))
    }
}

struct CapabilityRow: View {
    let note: CapabilityNote

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: 10) {
            Image(systemName: note.available ? "checkmark.circle.fill" : "xmark.circle.fill")
                .foregroundStyle(note.available ? Theme.accent : Theme.textSecondary)
            VStack(alignment: .leading, spacing: 2) {
                Text(note.title)
                    .font(.subheadline.weight(.medium))
                    .foregroundStyle(Theme.text)
                Text(note.detail)
                    .font(.caption)
                    .foregroundStyle(Theme.textSecondary)
            }
        }
        .padding(.vertical, 3)
    }
}

struct ProtocolArticle: View {
    let title: String
    let subtitle: String
    let points: [String]

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(alignment: .firstTextBaseline, spacing: 8) {
                Text(title)
                    .font(.headline)
                    .foregroundStyle(Theme.accentBlue)
                Text(subtitle)
                    .font(.caption)
                    .foregroundStyle(Theme.textSecondary)
            }
            ForEach(points, id: \.self) { point in
                HStack(alignment: .firstTextBaseline, spacing: 8) {
                    Text("•").foregroundStyle(Theme.accent)
                    Text(point)
                        .font(.subheadline)
                        .foregroundStyle(Theme.text)
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

// MARK: - 信号三色分级

enum SignalGrade: String {
    case strong, medium, weak, none

    var label: String {
        switch self {
        case .strong: return "强"
        case .medium: return "中"
        case .weak: return "弱"
        case .none: return "—"
        }
    }

    var color: Color {
        switch self {
        case .strong: return Color(hex: "16A34A")
        case .medium: return Color(hex: "F59E0B")
        case .weak: return Color(hex: "EF4444")
        case .none: return Theme.textSecondary
        }
    }
}

enum SignalGrades {
    static func rsrp(_ value: Int?) -> SignalGrade { grade(value, -90, -105) }
    static func rsrq(_ value: Int?) -> SignalGrade { grade(value, -10, -17) }
    static func sinr(_ value: Int?) -> SignalGrade { grade(value, 13, 0) }
    static func rssi(_ value: Int?) -> SignalGrade { grade(value, -65, -85) }
    static func wifiRssi(_ value: Int?) -> SignalGrade { grade(value, -60, -70) }

    private static func grade(_ value: Int?, _ high: Int, _ low: Int) -> SignalGrade {
        guard let v = value, v != 0 else { return .none }
        if v >= high { return .strong }
        if v >= low { return .medium }
        return .weak
    }
}

struct SignalMetricRow: View {
    let label: String
    let value: Int?
    let unit: String
    let grade: SignalGrade

    var body: some View {
        HStack(spacing: 10) {
            Text(label).foregroundStyle(Theme.textSecondary)
            Spacer(minLength: 8)
            if let v = value {
                Text("\(v) \(unit)").foregroundStyle(grade.color)
            } else {
                Text("—").foregroundStyle(Theme.textSecondary)
            }
            Text(grade.label)
                .font(.caption2.weight(.semibold))
                .foregroundStyle(grade.color)
                .padding(.horizontal, 7)
                .padding(.vertical, 2)
                .background(grade.color.opacity(0.16))
                .clipShape(RoundedRectangle(cornerRadius: 5))
        }
        .font(.body)
        .padding(.vertical, 3)
    }
}

struct SignalLegend: View {
    var body: some View {
        HStack(spacing: 14) {
            ForEach([SignalGrade.strong, .medium, .weak], id: \.self) { grade in
                HStack(spacing: 5) {
                    RoundedRectangle(cornerRadius: 3)
                        .fill(grade.color)
                        .frame(width: 10, height: 10)
                    Text(grade.label)
                        .font(.caption)
                        .foregroundStyle(Theme.textSecondary)
                }
            }
        }
    }
}

struct SignalInputRow: View {
    let label: String
    let unit: String
    @Binding var text: String
    let grade: SignalGrade

    var body: some View {
        HStack(spacing: 10) {
            Text(label)
                .frame(width: 52, alignment: .leading)
                .foregroundStyle(Theme.textSecondary)
            TextField("输入数值", text: $text)
                .keyboardType(.numbersAndPunctuation)
                .textFieldStyle(.roundedBorder)
            Text(unit)
                .font(.caption)
                .foregroundStyle(Theme.textSecondary)
            Text(grade.label)
                .font(.caption2.weight(.semibold))
                .foregroundStyle(grade.color)
                .padding(.horizontal, 7)
                .padding(.vertical, 2)
                .background(grade.color.opacity(0.16))
                .clipShape(RoundedRectangle(cornerRadius: 5))
        }
        .font(.subheadline)
    }
}

struct ChannelItem: Identifiable {
    let id = UUID()
    let channel: Int
    let rssi: Int
    let current: Bool

    var grade: SignalGrade { SignalGrades.wifiRssi(rssi) }
    var height: CGFloat { CGFloat(max(8, min(78, (rssi + 100) * 78 / 75))) }
}

struct ChannelStrengthChart: View {
    let items: [ChannelItem]

    var body: some View {
        Group {
            if items.isEmpty {
                Text("尚未录入信道数据，可在下方添加")
                    .font(.caption)
                    .foregroundStyle(Theme.textSecondary)
            } else {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(alignment: .bottom, spacing: 6) {
                        ForEach(items.sorted { $0.channel < $1.channel }) { item in
                            VStack(spacing: 2) {
                                Text("\(item.rssi)")
                                    .font(.caption2)
                                    .foregroundStyle(item.grade.color)
                                RoundedRectangle(cornerRadius: 4)
                                    .fill(item.grade.color)
                                    .frame(width: 22, height: item.height)
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 4)
                                            .stroke(item.current ? Theme.accentBlue : Color.clear,
                                                    lineWidth: item.current ? 1.5 : 0)
                                    )
                                Text("\(item.channel)")
                                    .font(.caption2)
                                    .foregroundStyle(item.current ? Theme.accentBlue : Theme.textSecondary)
                            }
                        }
                    }
                    .padding(.vertical, 4)
                }
            }
        }
    }
}
