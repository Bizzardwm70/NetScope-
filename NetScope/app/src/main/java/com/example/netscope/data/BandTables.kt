package com.example.netscope.data

import kotlin.math.roundToInt

data class NrBandDef(
    val number: Int,
    val dlStartMhz: Int,
    val dlEndMhz: Int,
    val duplex: String,
)

data class LteBandDef(
    val number: Int,
    val dlStartMhz: Int,
    val dlEndMhz: Int,
    val alias: String,
)

/**
 * 3GPP TS 38.101-1 / -2 常用 NR 频段（下行频率范围，MHz）。
 * n77 / n78 等频段频率范围有重叠，匹配时优先选择范围更窄的频段。
 */
val NR_BANDS: List<NrBandDef> = listOf(
    NrBandDef(1, 2110, 2170, "FDD"),
    NrBandDef(2, 1930, 1990, "FDD"),
    NrBandDef(3, 1805, 1880, "FDD"),
    NrBandDef(5, 869, 894, "FDD"),
    NrBandDef(7, 2620, 2690, "FDD"),
    NrBandDef(8, 925, 960, "FDD"),
    NrBandDef(12, 729, 746, "FDD"),
    NrBandDef(14, 758, 768, "FDD"),
    NrBandDef(18, 860, 875, "FDD"),
    NrBandDef(20, 860, 900, "FDD"),
    NrBandDef(25, 1930, 1995, "FDD"),
    NrBandDef(26, 859, 894, "FDD"),
    NrBandDef(28, 703, 748, "FDD"),
    NrBandDef(30, 2350, 2360, "FDD"),
    NrBandDef(34, 2010, 2025, "TDD"),
    NrBandDef(38, 2570, 2620, "TDD"),
    NrBandDef(39, 1880, 1920, "TDD"),
    NrBandDef(40, 2300, 2400, "TDD"),
    NrBandDef(41, 2496, 2690, "TDD"),
    NrBandDef(48, 3550, 3700, "TDD"),
    NrBandDef(50, 1432, 1517, "TDD"),
    NrBandDef(51, 1427, 1432, "TDD"),
    NrBandDef(53, 2400, 2500, "TDD"),
    NrBandDef(65, 2110, 2200, "FDD"),
    NrBandDef(66, 2110, 2200, "FDD"),
    NrBandDef(67, 738, 758, "SDL"),
    NrBandDef(70, 1995, 2020, "FDD"),
    NrBandDef(71, 617, 652, "FDD"),
    NrBandDef(74, 1475, 1517, "FDD"),
    NrBandDef(75, 1432, 1517, "SDL"),
    NrBandDef(76, 1427, 1432, "SDL"),
    NrBandDef(77, 3300, 4200, "TDD"),
    NrBandDef(78, 3300, 3800, "TDD"),
    NrBandDef(79, 4400, 5000, "TDD"),
    NrBandDef(90, 2496, 2690, "TDD"),
    NrBandDef(96, 5925, 7125, "TDD"),
    NrBandDef(257, 26500, 29500, "TDD"),
    NrBandDef(258, 24250, 27500, "TDD"),
    NrBandDef(259, 39500, 43500, "TDD"),
    NrBandDef(260, 37000, 40000, "TDD"),
    NrBandDef(261, 27500, 28350, "TDD"),
)

/** 3GPP TS 36.101 常用 LTE 频段（下行频率范围，MHz） */
val LTE_BANDS: List<LteBandDef> = listOf(
    LteBandDef(1, 2110, 2170, "2100 MHz"),
    LteBandDef(2, 1930, 1990, "1900 MHz"),
    LteBandDef(3, 1805, 1880, "1800 MHz"),
    LteBandDef(4, 2110, 2155, "AWS"),
    LteBandDef(5, 869, 894, "850 MHz"),
    LteBandDef(7, 2620, 2690, "2600 MHz"),
    LteBandDef(8, 925, 960, "900 MHz"),
    LteBandDef(12, 729, 746, "700 MHz"),
    LteBandDef(13, 746, 756, "700 MHz"),
    LteBandDef(17, 734, 746, "700 MHz"),
    LteBandDef(20, 791, 821, "800 MHz"),
    LteBandDef(25, 1930, 1995, "1900 MHz"),
    LteBandDef(26, 859, 894, "850 MHz"),
    LteBandDef(28, 703, 748, "700 MHz"),
    LteBandDef(32, 1452, 1496, "1500 MHz"),
    LteBandDef(34, 2010, 2025, "2100 MHz"),
    LteBandDef(38, 2570, 2620, "2600 MHz"),
    LteBandDef(39, 1880, 1920, "1900 MHz"),
    LteBandDef(40, 2300, 2400, "2300 MHz"),
    LteBandDef(41, 2496, 2690, "2600 MHz"),
    LteBandDef(42, 3400, 3600, "3500 MHz"),
    LteBandDef(43, 3600, 3800, "3700 MHz"),
    LteBandDef(66, 2110, 2200, "1700/2100 MHz"),
    LteBandDef(71, 617, 652, "600 MHz"),
)

/**
 * NR-ARFCN → 频率（MHz），依据 3GPP TS 38.101 全球频率栅格。
 * 0 ≤ n < 600000:            F_REF = 0,        F_STEP = 5 kHz
 * 600000 ≤ n < 2016667:      F_REF = 3000 MHz, F_STEP = 15 kHz
 * 2016667 ≤ n < 2099999:     F_REF = 24250.08, F_STEP = 60 kHz
 */
fun nrArfcnToFrequencyMhz(arfcn: Int): Double? = when (arfcn) {
    in 0 until 600_000 -> arfcn * 0.005
    in 600_000 until 2_016_667 -> 3000.0 + (arfcn - 600_000) * 0.015
    in 2_016_667 until 2_100_000 -> 24250.08 + (arfcn - 2_016_667) * 0.06
    else -> null
}

/** 根据 NR-ARFCN 反推频段号；重叠频段取范围更窄者 */
fun nrArfcnToBand(arfcn: Int): NrBandDef? {
    val freq = nrArfcnToFrequencyMhz(arfcn) ?: return null
    return NR_BANDS
        .filter { it.duplex != "SDL" && freq >= it.dlStartMhz - 1 && freq <= it.dlEndMhz + 1 }
        .minByOrNull { it.dlEndMhz - it.dlStartMhz }
}

fun lteBandInfo(number: Int): LteBandDef? = LTE_BANDS.firstOrNull { it.number == number }

fun formatMhz(mhz: Double): String = "${mhz.roundToInt()} MHz"
