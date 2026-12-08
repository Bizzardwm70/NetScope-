import Foundation

// MARK: - 频段定义

struct NrBandDef {
    let number: Int
    let dlStartMhz: Int
    let dlEndMhz: Int
    let duplex: String
}

struct LteBandDef {
    let number: Int
    let dlStartMhz: Int
    let dlEndMhz: Int
    let alias: String
}

/// 3GPP TS 38.101-1 / -2 常用 NR 频段（下行频率范围，MHz）。
/// n77 / n78 等频段频率范围有重叠，匹配时优先选择范围更窄的频段。
let nrBands: [NrBandDef] = [
    NrBandDef(number: 1, dlStartMhz: 2110, dlEndMhz: 2170, duplex: "FDD"),
    NrBandDef(number: 2, dlStartMhz: 1930, dlEndMhz: 1990, duplex: "FDD"),
    NrBandDef(number: 3, dlStartMhz: 1805, dlEndMhz: 1880, duplex: "FDD"),
    NrBandDef(number: 5, dlStartMhz: 869, dlEndMhz: 894, duplex: "FDD"),
    NrBandDef(number: 7, dlStartMhz: 2620, dlEndMhz: 2690, duplex: "FDD"),
    NrBandDef(number: 8, dlStartMhz: 925, dlEndMhz: 960, duplex: "FDD"),
    NrBandDef(number: 12, dlStartMhz: 729, dlEndMhz: 746, duplex: "FDD"),
    NrBandDef(number: 14, dlStartMhz: 758, dlEndMhz: 768, duplex: "FDD"),
    NrBandDef(number: 18, dlStartMhz: 860, dlEndMhz: 875, duplex: "FDD"),
    NrBandDef(number: 20, dlStartMhz: 860, dlEndMhz: 900, duplex: "FDD"),
    NrBandDef(number: 25, dlStartMhz: 1930, dlEndMhz: 1995, duplex: "FDD"),
    NrBandDef(number: 26, dlStartMhz: 859, dlEndMhz: 894, duplex: "FDD"),
    NrBandDef(number: 28, dlStartMhz: 703, dlEndMhz: 748, duplex: "FDD"),
    NrBandDef(number: 30, dlStartMhz: 2350, dlEndMhz: 2360, duplex: "FDD"),
    NrBandDef(number: 34, dlStartMhz: 2010, dlEndMhz: 2025, duplex: "TDD"),
    NrBandDef(number: 38, dlStartMhz: 2570, dlEndMhz: 2620, duplex: "TDD"),
    NrBandDef(number: 39, dlStartMhz: 1880, dlEndMhz: 1920, duplex: "TDD"),
    NrBandDef(number: 40, dlStartMhz: 2300, dlEndMhz: 2400, duplex: "TDD"),
    NrBandDef(number: 41, dlStartMhz: 2496, dlEndMhz: 2690, duplex: "TDD"),
    NrBandDef(number: 48, dlStartMhz: 3550, dlEndMhz: 3700, duplex: "TDD"),
    NrBandDef(number: 50, dlStartMhz: 1432, dlEndMhz: 1517, duplex: "TDD"),
    NrBandDef(number: 51, dlStartMhz: 1427, dlEndMhz: 1432, duplex: "TDD"),
    NrBandDef(number: 53, dlStartMhz: 2400, dlEndMhz: 2500, duplex: "TDD"),
    NrBandDef(number: 65, dlStartMhz: 2110, dlEndMhz: 2200, duplex: "FDD"),
    NrBandDef(number: 66, dlStartMhz: 2110, dlEndMhz: 2200, duplex: "FDD"),
    NrBandDef(number: 67, dlStartMhz: 738, dlEndMhz: 758, duplex: "SDL"),
    NrBandDef(number: 70, dlStartMhz: 1995, dlEndMhz: 2020, duplex: "FDD"),
    NrBandDef(number: 71, dlStartMhz: 617, dlEndMhz: 652, duplex: "FDD"),
    NrBandDef(number: 74, dlStartMhz: 1475, dlEndMhz: 1517, duplex: "FDD"),
    NrBandDef(number: 75, dlStartMhz: 1432, dlEndMhz: 1517, duplex: "SDL"),
    NrBandDef(number: 76, dlStartMhz: 1427, dlEndMhz: 1432, duplex: "SDL"),
    NrBandDef(number: 77, dlStartMhz: 3300, dlEndMhz: 4200, duplex: "TDD"),
    NrBandDef(number: 78, dlStartMhz: 3300, dlEndMhz: 3800, duplex: "TDD"),
    NrBandDef(number: 79, dlStartMhz: 4400, dlEndMhz: 5000, duplex: "TDD"),
    NrBandDef(number: 90, dlStartMhz: 2496, dlEndMhz: 2690, duplex: "TDD"),
    NrBandDef(number: 96, dlStartMhz: 5925, dlEndMhz: 7125, duplex: "TDD"),
    NrBandDef(number: 257, dlStartMhz: 26500, dlEndMhz: 29500, duplex: "TDD"),
    NrBandDef(number: 258, dlStartMhz: 24250, dlEndMhz: 27500, duplex: "TDD"),
    NrBandDef(number: 259, dlStartMhz: 39500, dlEndMhz: 43500, duplex: "TDD"),
    NrBandDef(number: 260, dlStartMhz: 37000, dlEndMhz: 40000, duplex: "TDD"),
    NrBandDef(number: 261, dlStartMhz: 27500, dlEndMhz: 28350, duplex: "TDD"),
]

/// 3GPP TS 36.101 常用 LTE 频段（下行频率范围，MHz）
let lteBands: [LteBandDef] = [
    LteBandDef(number: 1, dlStartMhz: 2110, dlEndMhz: 2170, alias: "2100 MHz"),
    LteBandDef(number: 2, dlStartMhz: 1930, dlEndMhz: 1990, alias: "1900 MHz"),
    LteBandDef(number: 3, dlStartMhz: 1805, dlEndMhz: 1880, alias: "1800 MHz"),
    LteBandDef(number: 4, dlStartMhz: 2110, dlEndMhz: 2155, alias: "AWS"),
    LteBandDef(number: 5, dlStartMhz: 869, dlEndMhz: 894, alias: "850 MHz"),
    LteBandDef(number: 7, dlStartMhz: 2620, dlEndMhz: 2690, alias: "2600 MHz"),
    LteBandDef(number: 8, dlStartMhz: 925, dlEndMhz: 960, alias: "900 MHz"),
    LteBandDef(number: 12, dlStartMhz: 729, dlEndMhz: 746, alias: "700 MHz"),
    LteBandDef(number: 13, dlStartMhz: 746, dlEndMhz: 756, alias: "700 MHz"),
    LteBandDef(number: 17, dlStartMhz: 734, dlEndMhz: 746, alias: "700 MHz"),
    LteBandDef(number: 20, dlStartMhz: 791, dlEndMhz: 821, alias: "800 MHz"),
    LteBandDef(number: 25, dlStartMhz: 1930, dlEndMhz: 1995, alias: "1900 MHz"),
    LteBandDef(number: 26, dlStartMhz: 859, dlEndMhz: 894, alias: "850 MHz"),
    LteBandDef(number: 28, dlStartMhz: 703, dlEndMhz: 748, alias: "700 MHz"),
    LteBandDef(number: 32, dlStartMhz: 1452, dlEndMhz: 1496, alias: "1500 MHz"),
    LteBandDef(number: 34, dlStartMhz: 2010, dlEndMhz: 2025, alias: "2100 MHz"),
    LteBandDef(number: 38, dlStartMhz: 2570, dlEndMhz: 2620, alias: "2600 MHz"),
    LteBandDef(number: 39, dlStartMhz: 1880, dlEndMhz: 1920, alias: "1900 MHz"),
    LteBandDef(number: 40, dlStartMhz: 2300, dlEndMhz: 2400, alias: "2300 MHz"),
    LteBandDef(number: 41, dlStartMhz: 2496, dlEndMhz: 2690, alias: "2600 MHz"),
    LteBandDef(number: 42, dlStartMhz: 3400, dlEndMhz: 3600, alias: "3500 MHz"),
    LteBandDef(number: 43, dlStartMhz: 3600, dlEndMhz: 3800, alias: "3700 MHz"),
    LteBandDef(number: 66, dlStartMhz: 2110, dlEndMhz: 2200, alias: "1700/2100 MHz"),
    LteBandDef(number: 71, dlStartMhz: 617, dlEndMhz: 652, alias: "600 MHz"),
]

/// NR-ARFCN → 频率（MHz），依据 3GPP TS 38.104 全球频率栅格。
/// 0 ≤ n < 600000:        F_REF = 0,        F_STEP = 5 kHz
/// 600000 ≤ n < 2016667:  F_REF = 3000 MHz, F_STEP = 15 kHz
/// 2016667 ≤ n < 2099999: F_REF = 24250.08, F_STEP = 60 kHz
func nrArfcnToFrequencyMhz(_ arfcn: Int) -> Double? {
    switch arfcn {
    case 0..<600_000:
        return Double(arfcn) * 0.005
    case 600_000..<2_016_667:
        return 3000.0 + Double(arfcn - 600_000) * 0.015
    case 2_016_667..<2_100_000:
        return 24250.08 + Double(arfcn - 2_016_667) * 0.06
    default:
        return nil
    }
}

/// 根据 NR-ARFCN 反推频段号；重叠频段取范围更窄者。
func nrArfcnToBand(_ arfcn: Int) -> NrBandDef? {
    guard let freq = nrArfcnToFrequencyMhz(arfcn) else { return nil }
    return nrBands
        .filter { $0.duplex != "SDL" && freq >= Double($0.dlStartMhz - 1) && freq <= Double($0.dlEndMhz + 1) }
        .min { $0.dlEndMhz - $0.dlStartMhz < $1.dlEndMhz - $1.dlStartMhz }
}

func lteBandInfo(_ number: Int) -> LteBandDef? {
    lteBands.first { $0.number == number }
}

func formatMhz(_ mhz: Double) -> String {
    "\(Int(mhz.rounded())) MHz"
}
