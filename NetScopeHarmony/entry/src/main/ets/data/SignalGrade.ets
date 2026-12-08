import { ApItem } from '../model/Models';

/** 三色信号分级工具。强/中/弱分别对应绿/黄/红。 */
export const GRADE_STRONG: string = 'strong';
export const GRADE_MEDIUM: string = 'medium';
export const GRADE_WEAK: string = 'weak';
export const GRADE_NONE: string = 'none';

export const COLOR_STRONG: string = '#16A34A';
export const COLOR_MEDIUM: string = '#F59E0B';
export const COLOR_WEAK: string = '#EF4444';
export const COLOR_NONE: string = '#94A3B8';

/**
 * 分级阈值（行业常用口径）
 * RSRP: >= -90 强, >= -105 中, 其余弱
 * RSRQ: >= -10 强, >= -17 中, 其余弱
 * SINR: >= 13 强, >= 0 中, 其余弱
 * RSSI: >= -65 强, >= -85 中, 其余弱
 * Wi-Fi RSSI: >= -60 强, >= -70 中, 其余弱
 */
function grade(value: number, high: number, low: number): string {
  if (!isFinite(value) || value === 0) {
    return GRADE_NONE;
  }
  if (value >= high) {
    return GRADE_STRONG;
  }
  if (value >= low) {
    return GRADE_MEDIUM;
  }
  return GRADE_WEAK;
}

export function gradeRsrp(value: number): string {
  return grade(value, -90, -105);
}

export function gradeRsrq(value: number): string {
  return grade(value, -10, -17);
}

export function gradeSinr(value: number): string {
  return grade(value, 13, 0);
}

export function gradeRssi(value: number): string {
  return grade(value, -65, -85);
}

export function gradeWifiRssi(value: number): string {
  return grade(value, -60, -70);
}

export function gradeColor(value: string): string {
  if (value === GRADE_STRONG) {
    return COLOR_STRONG;
  }
  if (value === GRADE_MEDIUM) {
    return COLOR_MEDIUM;
  }
  if (value === GRADE_WEAK) {
    return COLOR_WEAK;
  }
  return COLOR_NONE;
}

export function gradeLabel(value: string): string {
  if (value === GRADE_STRONG) {
    return '强';
  }
  if (value === GRADE_MEDIUM) {
    return '中';
  }
  if (value === GRADE_WEAK) {
    return '弱';
  }
  return '—';
}

export function gradeBg(value: string): string {
  const color: string = gradeColor(value);
  if (value === GRADE_STRONG) {
    return '#DCFCE7';
  }
  if (value === GRADE_MEDIUM) {
    return '#FEF3C7';
  }
  if (value === GRADE_WEAK) {
    return '#FEE2E2';
  }
  return '#F1F5F9';
}

/** 信道强度图单根柱子 */
export class ChannelBarItem {
  band: string;
  channel: number;
  rssi: number;
  color: string;
  height: number;
  current: boolean;

  constructor(band: string, channel: number, rssi: number, color: string,
    height: number, current: boolean) {
    this.band = band;
    this.channel = channel;
    this.rssi = rssi;
    this.color = color;
    this.height = height;
    this.current = current;
  }
}

/**
 * 按频段与信道聚合扫描结果，同一信道取最强 AP。
 * 返回顺序：2.4 GHz -> 5 GHz -> 6 GHz，频段内按信道号升序。
 */
export function buildChannelItems(aps: ApItem[], currentChannel: number): ChannelBarItem[] {
  const keys: string[] = [];
  const best: Map<string, ApItem> = new Map<string, ApItem>();

  for (const ap of aps) {
    if (ap.channel <= 0 || ap.band.length === 0 || ap.band === '—') {
      continue;
    }
    const key: string = ap.band + '|' + ap.channel.toString();
    if (!best.has(key) || ap.rssi > (best.get(key) as ApItem).rssi) {
      best.set(key, ap);
      if (keys.indexOf(key) < 0) {
        keys.push(key);
      }
    }
  }

  keys.sort((a: string, b: string): number => {
    const bandA: string = a.split('|')[0];
    const bandB: string = b.split('|')[0];
    if (bandA !== bandB) {
      return bandA < bandB ? -1 : 1;
    }
    return Number(a.split('|')[1]) - Number(b.split('|')[1]);
  });

  const result: ChannelBarItem[] = [];
  for (const key of keys) {
    const ap: ApItem | undefined = best.get(key);
    if (ap === undefined) {
      continue;
    }
    const g: string = gradeWifiRssi(ap.rssi);
    const rawHeight: number = Math.max(9, Math.min(78, (ap.rssi + 100) / 75 * 78));
    result.push(new ChannelBarItem(
      ap.band, ap.channel, ap.rssi, gradeColor(g), rawHeight, ap.channel === currentChannel));
  }
  return result;
}
