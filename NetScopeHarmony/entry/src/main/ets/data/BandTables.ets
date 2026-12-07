import { BandResult } from '../model/Models';

export interface NrBandDef {
  number: number;
  dlStartMhz: number;
  dlEndMhz: number;
  duplex: string;
}

export interface LteBandDef {
  number: number;
  dlStartMhz: number;
  dlEndMhz: number;
  alias: string;
}

/** 3GPP TS 38.101-1 / -2 常用 NR 频段（下行频率范围，MHz）。 */
export const NR_BANDS: NrBandDef[] = [
  { number: 1, dlStartMhz: 2110, dlEndMhz: 2170, duplex: 'FDD' },
  { number: 2, dlStartMhz: 1930, dlEndMhz: 1990, duplex: 'FDD' },
  { number: 3, dlStartMhz: 1805, dlEndMhz: 1880, duplex: 'FDD' },
  { number: 5, dlStartMhz: 869, dlEndMhz: 894, duplex: 'FDD' },
  { number: 7, dlStartMhz: 2620, dlEndMhz: 2690, duplex: 'FDD' },
  { number: 8, dlStartMhz: 925, dlEndMhz: 960, duplex: 'FDD' },
  { number: 12, dlStartMhz: 729, dlEndMhz: 746, duplex: 'FDD' },
  { number: 14, dlStartMhz: 758, dlEndMhz: 768, duplex: 'FDD' },
  { number: 18, dlStartMhz: 860, dlEndMhz: 875, duplex: 'FDD' },
  { number: 20, dlStartMhz: 860, dlEndMhz: 900, duplex: 'FDD' },
  { number: 25, dlStartMhz: 1930, dlEndMhz: 1995, duplex: 'FDD' },
  { number: 26, dlStartMhz: 859, dlEndMhz: 894, duplex: 'FDD' },
  { number: 28, dlStartMhz: 703, dlEndMhz: 748, duplex: 'FDD' },
  { number: 30, dlStartMhz: 2350, dlEndMhz: 2360, duplex: 'FDD' },
  { number: 34, dlStartMhz: 2010, dlEndMhz: 2025, duplex: 'TDD' },
  { number: 38, dlStartMhz: 2570, dlEndMhz: 2620, duplex: 'TDD' },
  { number: 39, dlStartMhz: 1880, dlEndMhz: 1920, duplex: 'TDD' },
  { number: 40, dlStartMhz: 2300, dlEndMhz: 2400, duplex: 'TDD' },
  { number: 41, dlStartMhz: 2496, dlEndMhz: 2690, duplex: 'TDD' },
  { number: 48, dlStartMhz: 3550, dlEndMhz: 3700, duplex: 'TDD' },
  { number: 50, dlStartMhz: 1432, dlEndMhz: 1517, duplex: 'TDD' },
  { number: 51, dlStartMhz: 1427, dlEndMhz: 1432, duplex: 'TDD' },
  { number: 53, dlStartMhz: 2400, dlEndMhz: 2500, duplex: 'TDD' },
  { number: 65, dlStartMhz: 2110, dlEndMhz: 2200, duplex: 'FDD' },
  { number: 66, dlStartMhz: 2110, dlEndMhz: 2200, duplex: 'FDD' },
  { number: 67, dlStartMhz: 738, dlEndMhz: 758, duplex: 'SDL' },
  { number: 70, dlStartMhz: 1995, dlEndMhz: 2020, duplex: 'FDD' },
  { number: 71, dlStartMhz: 617, dlEndMhz: 652, duplex: 'FDD' },
  { number: 74, dlStartMhz: 1475, dlEndMhz: 1517, duplex: 'FDD' },
  { number: 75, dlStartMhz: 1432, dlEndMhz: 1517, duplex: 'SDL' },
  { number: 76, dlStartMhz: 1427, dlEndMhz: 1432, duplex: 'SDL' },
  { number: 77, dlStartMhz: 3300, dlEndMhz: 4200, duplex: 'TDD' },
  { number: 78, dlStartMhz: 3300, dlEndMhz: 3800, duplex: 'TDD' },
  { number: 79, dlStartMhz: 4400, dlEndMhz: 5000, duplex: 'TDD' },
  { number: 90, dlStartMhz: 2496, dlEndMhz: 2690, duplex: 'TDD' },
  { number: 96, dlStartMhz: 5925, dlEndMhz: 7125, duplex: 'TDD' },
  { number: 257, dlStartMhz: 26500, dlEndMhz: 29500, duplex: 'TDD' },
  { number: 258, dlStartMhz: 24250, dlEndMhz: 27500, duplex: 'TDD' },
  { number: 259, dlStartMhz: 39500, dlEndMhz: 43500, duplex: 'TDD' },
  { number: 260, dlStartMhz: 37000, dlEndMhz: 40000, duplex: 'TDD' },
  { number: 261, dlStartMhz: 27500, dlEndMhz: 28350, duplex: 'TDD' }
];

/** 3GPP TS 36.101 常用 LTE 频段（下行频率范围，MHz）。 */
export const LTE_BANDS: LteBandDef[] = [
  { number: 1, dlStartMhz: 2110, dlEndMhz: 2170, alias: '2100 MHz' },
  { number: 2, dlStartMhz: 1930, dlEndMhz: 1990, alias: '1900 MHz' },
  { number: 3, dlStartMhz: 1805, dlEndMhz: 1880, alias: '1800 MHz' },
  { number: 4, dlStartMhz: 2110, dlEndMhz: 2155, alias: 'AWS' },
  { number: 5, dlStartMhz: 869, dlEndMhz: 894, alias: '850 MHz' },
  { number: 7, dlStartMhz: 2620, dlEndMhz: 2690, alias: '2600 MHz' },
  { number: 8, dlStartMhz: 925, dlEndMhz: 960, alias: '900 MHz' },
  { number: 12, dlStartMhz: 729, dlEndMhz: 746, alias: '700 MHz' },
  { number: 13, dlStartMhz: 746, dlEndMhz: 756, alias: '700 MHz' },
  { number: 17, dlStartMhz: 734, dlEndMhz: 746, alias: '700 MHz' },
  { number: 20, dlStartMhz: 791, dlEndMhz: 821, alias: '800 MHz' },
  { number: 25, dlStartMhz: 1930, dlEndMhz: 1995, alias: '1900 MHz' },
  { number: 26, dlStartMhz: 859, dlEndMhz: 894, alias: '850 MHz' },
  { number: 28, dlStartMhz: 703, dlEndMhz: 748, alias: '700 MHz' },
  { number: 32, dlStartMhz: 1452, dlEndMhz: 1496, alias: '1500 MHz' },
  { number: 34, dlStartMhz: 2010, dlEndMhz: 2025, alias: '2100 MHz' },
  { number: 38, dlStartMhz: 2570, dlEndMhz: 2620, alias: '2600 MHz' },
  { number: 39, dlStartMhz: 1880, dlEndMhz: 1920, alias: '1900 MHz' },
  { number: 40, dlStartMhz: 2300, dlEndMhz: 2400, alias: '2300 MHz' },
  { number: 41, dlStartMhz: 2496, dlEndMhz: 2690, alias: '2600 MHz' },
  { number: 42, dlStartMhz: 3400, dlEndMhz: 3600, alias: '3500 MHz' },
  { number: 43, dlStartMhz: 3600, dlEndMhz: 3800, alias: '3700 MHz' },
  { number: 66, dlStartMhz: 2110, dlEndMhz: 2200, alias: '1700/2100 MHz' },
  { number: 71, dlStartMhz: 617, dlEndMhz: 652, alias: '600 MHz' }
];

/** NR-ARFCN → 频率（MHz），依据 3GPP TS 38.101 全球频率栅格。 */
export function nrArfcnToFrequencyMhz(arfcn: number): number {
  if (arfcn < 0 || arfcn > 3279165) {
    return -1;
  }
  if (arfcn < 600000) {
    return arfcn * 0.005;
  }
  if (arfcn < 2016667) {
    return 3000 + (arfcn - 600000) * 0.015;
  }
  if (arfcn < 2099999) {
    return 24250.08 + (arfcn - 2016667) * 0.06;
  }
  return -1;
}

/** 根据 NR-ARFCN 反推频段号；重叠频段取范围更窄者。 */
export function nrArfcnToBand(arfcn: number): NrBandDef | null {
  const freq = nrArfcnToFrequencyMhz(arfcn);
  if (freq < 0) {
    return null;
  }
  let best: NrBandDef | null = null;
  for (const band of NR_BANDS) {
    if (band.duplex === 'SDL') {
      continue;
    }
    if (freq >= band.dlStartMhz - 1 && freq <= band.dlEndMhz + 1) {
      if (best === null || (band.dlEndMhz - band.dlStartMhz) < (best.dlEndMhz - best.dlStartMhz)) {
        best = band;
      }
    }
  }
  return best;
}

export function resolveNrArfcn(arfcn: number): BandResult {
  const result = new BandResult();
  result.arfcn = arfcn;
  const freq = nrArfcnToFrequencyMhz(arfcn);
  if (freq < 0) {
    result.bandName = '无效 ARFCN';
    result.range = 'NR-ARFCN 范围应为 0 - 3279165';
    return result;
  }
  result.frequencyMhz = freq;
  const band = nrArfcnToBand(arfcn);
  if (band === null) {
    result.bandName = '未匹配常用频段';
    result.range = '该频率不在常用 NR 频段表内';
    return result;
  }
  result.bandName = 'n' + band.number.toString();
  result.range = band.dlStartMhz.toString() + ' - ' + band.dlEndMhz.toString() + ' MHz';
  result.duplex = band.duplex;
  result.valid = true;
  return result;
}

export function formatMhz(mhz: number): string {
  if (mhz <= 0) {
    return '—';
  }
  return mhz.toFixed(1) + ' MHz';
}
