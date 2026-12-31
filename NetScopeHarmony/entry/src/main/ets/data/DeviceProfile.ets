import { deviceInfo } from '@kit.BasicServicesKit';

export const FIVE_A_NOTE: string = '5A 是 5G 和 4G 智能优选网络';
export const API_NOTICE: string =
  '华为 Mate 60 系列及以后的华为新机系统不再开放相关 API 接口，' +
  'NR-ARFCN、RSRP / RSRQ / SINR、小区频段等底层参数无法读取。';

/**
 * 识别华为 Mate 60 系列及以后的纯血鸿蒙设备（HarmonyOS NEXT / 5+）。
 * 该类机型应用侧无法读取底层无线测量参数，系统以「5A」表示 5G 与 4G 智能优选网络。
 */
export class DeviceProfile {
  marketName: string = '';
  productModel: string = '';
  osFullName: string = '';
  isHuawei: boolean = false;
  isHarmonyNext: boolean = false;
  isMate60OrLater: boolean = false;
  apiRestricted: boolean = false;
  show5A: boolean = false;

  fiveALabel(operator: string): string {
    if (operator.length > 0 && operator !== '—') {
      return operator + ' 5A';
    }
    return '5A 网络';
  }

  static detect(): DeviceProfile {
    const profile: DeviceProfile = new DeviceProfile();
    profile.marketName = deviceInfo.marketName ?? '';
    profile.productModel = deviceInfo.productModel ?? '';
    profile.osFullName = deviceInfo.osFullName ?? '';
    const alias: string = deviceInfo.productModelAlias ?? '';
    const brand: string = (deviceInfo.brand ?? '').toLowerCase();
    const osName: string = profile.osFullName.toLowerCase();
    const combined: string = (profile.marketName + ' ' + profile.productModel + ' ' + alias).toLowerCase();

    profile.isHuawei = brand.includes('huawei') || brand.includes('harmony') || osName.includes('harmonyos');
    profile.isHarmonyNext = profile.isHuawei && (
      profile.osFullName.toUpperCase().includes('NEXT') ||
      (deviceInfo.majorVersion ?? 0) >= 5
    );

    const pre60: string[] = [
      'mate 50', 'mate50', 'mate x3', 'p60', 'p50', 'p40', 'p30',
      'nova 11', 'nova 10', 'nova 9', 'pocket s', 'enjoy 70',
    ];
    const mate60Plus: string[] = [
      'mate 60', 'mate60', 'mate 70', 'mate70', 'mate 80', 'mate80',
      'mate 90', 'mate90', 'mate x5', 'mate x6', 'mate x7', 'mate xt',
      'pura 70', 'pura70', 'pura 80', 'pura80', 'pura 90', 'pura x',
      'nova 12', 'nova 13', 'nova 14', 'nova 15', 'pocket 2',
    ];
    const isPre60: boolean = pre60.some((key: string) => combined.includes(key));
    const isPlus: boolean = mate60Plus.some((key: string) => combined.includes(key)) ||
      profile.hasModelPrefix(combined);

    profile.isMate60OrLater = profile.isHuawei && !isPre60 && (isPlus || profile.isHarmonyNext);
    profile.apiRestricted = profile.isHuawei && profile.isMate60OrLater;
    profile.show5A = profile.apiRestricted && profile.isHarmonyNext;
    return profile;
  }

  private hasModelPrefix(combined: string): boolean {
    const prefixes: string[] = [
      'aln', 'bra', 'ada', 'cea', 'lna', 'pla', 'hbn', 'alt', 'nxt', 'vyg', 'mna', 'grl', 'tna',
    ];
    for (const prefix of prefixes) {
      if (combined.startsWith(prefix) || combined.includes(prefix + '-') || combined.includes(prefix + '_')) {
        return true;
      }
    }
    return false;
  }
}
