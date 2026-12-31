import { radio, data } from '@kit.TelephonyKit';
import { wifiManager } from '@kit.ConnectivityKit';
import { connection, statistics } from '@kit.NetworkKit';
import {
  ApItem,
  CellularSnapshot,
  LinkInfo,
  SignalItem,
  Throughput,
  WifiSnapshot
} from '../model/Models';
import { DeviceProfile } from './DeviceProfile';

let lastCellRx: number = -1;
let lastCellTx: number = -1;
let lastCellAt: number = 0;
let lastWifiRx: number = -1;
let lastWifiTx: number = -1;
let lastWifiAt: number = 0;

function rateMbps(current: number, previous: number, seconds: number): number {
  if (current < 0 || previous < 0 || current < previous || seconds <= 0) {
    return 0;
  }
  return (current - previous) * 8 / seconds / 1000000;
}

async function sampleCellular(): Promise<Throughput> {
  try {
    const rx: number = await statistics.getCellularRxBytes();
    const tx: number = await statistics.getCellularTxBytes();
    const now: number = Date.now();
    const result = new Throughput(0, 0);
    if (lastCellRx >= 0 && lastCellTx >= 0 && now - lastCellAt >= 700) {
      const seconds = (now - lastCellAt) / 1000;
      result.downMbps = rateMbps(rx, lastCellRx, seconds);
      result.upMbps = rateMbps(tx, lastCellTx, seconds);
    }
    lastCellRx = rx;
    lastCellTx = tx;
    lastCellAt = now;
    return result;
  } catch (error) {
    return new Throughput(0, 0);
  }
}

async function sampleWifi(): Promise<Throughput> {
  try {
    const rx: number = await statistics.getIfaceRxBytes('wlan0');
    const tx: number = await statistics.getIfaceTxBytes('wlan0');
    const now: number = Date.now();
    const result = new Throughput(0, 0);
    if (lastWifiRx >= 0 && lastWifiTx >= 0 && now - lastWifiAt >= 700) {
      const seconds = (now - lastWifiAt) / 1000;
      result.downMbps = rateMbps(rx, lastWifiRx, seconds);
      result.upMbps = rateMbps(tx, lastWifiTx, seconds);
    }
    lastWifiRx = rx;
    lastWifiTx = tx;
    lastWifiAt = now;
    return result;
  } catch (error) {
    return new Throughput(0, 0);
  }
}

function getSlotId(): number {
  try {
    const slot = data.getDefaultCellularDataSlotIdSync();
    return slot >= 0 ? slot : 0;
  } catch (error) {
    return 0;
  }
}

export function radioTechText(value: radio.RadioTechnology): string {
  switch (value) {
    case radio.RadioTechnology.RADIO_TECHNOLOGY_NR:
      return '5G NR';
    case radio.RadioTechnology.RADIO_TECHNOLOGY_LTE_CA:
      return '4G LTE CA';
    case radio.RadioTechnology.RADIO_TECHNOLOGY_LTE:
      return '4G LTE';
    case radio.RadioTechnology.RADIO_TECHNOLOGY_TD_SCDMA:
      return '3G TD-SCDMA';
    case radio.RadioTechnology.RADIO_TECHNOLOGY_WCDMA:
    case radio.RadioTechnology.RADIO_TECHNOLOGY_HSPA:
    case radio.RadioTechnology.RADIO_TECHNOLOGY_HSPAP:
      return '3G WCDMA/HSPA';
    case radio.RadioTechnology.RADIO_TECHNOLOGY_EVDO:
    case radio.RadioTechnology.RADIO_TECHNOLOGY_EHRPD:
      return '3G CDMA2000 EV-DO';
    case radio.RadioTechnology.RADIO_TECHNOLOGY_1XRTT:
      return '2G CDMA 1x';
    case radio.RadioTechnology.RADIO_TECHNOLOGY_GSM:
      return '2G GSM';
    case radio.RadioTechnology.RADIO_TECHNOLOGY_IWLAN:
      return 'IWLAN';
    default:
      return '未知';
  }
}

function networkTypeText(value: radio.NetworkType): string {
  switch (value) {
    case radio.NetworkType.NETWORK_TYPE_NR:
      return 'NR (5G)';
    case radio.NetworkType.NETWORK_TYPE_LTE:
      return 'LTE (4G)';
    case radio.NetworkType.NETWORK_TYPE_TDSCDMA:
      return 'TD-SCDMA (3G)';
    case radio.NetworkType.NETWORK_TYPE_WCDMA:
      return 'WCDMA (3G)';
    case radio.NetworkType.NETWORK_TYPE_CDMA:
      return 'CDMA (2G/3G)';
    case radio.NetworkType.NETWORK_TYPE_GSM:
      return 'GSM (2G)';
    default:
      return '未知制式';
  }
}

function nsaStateText(value: radio.NsaState): string {
  switch (value) {
    case radio.NsaState.NSA_STATE_NOT_SUPPORT:
      return '不支持 NSA';
    case radio.NsaState.NSA_STATE_NO_DETECT:
      return '支持 NSA · 未检测 NR';
    case radio.NsaState.NSA_STATE_CONNECTED_DETECT:
      return 'LTE 连接 · 已检测 NR';
    case radio.NsaState.NSA_STATE_IDLE_DETECT:
      return 'LTE 空闲 · 已检测 NR';
    case radio.NsaState.NSA_STATE_DUAL_CONNECTED:
      return 'EN-DC 双连接 (NSA 5G)';
    case radio.NsaState.NSA_STATE_SA_ATTACHED:
      return '5G SA 已附着';
    default:
      return '未知';
  }
}

function regStateText(value: radio.RegState): string {
  switch (value) {
    case radio.RegState.REG_STATE_IN_SERVICE:
      return '已注册';
    case radio.RegState.REG_STATE_EMERGENCY_CALL_ONLY:
      return '仅紧急呼叫';
    case radio.RegState.REG_STATE_NO_SERVICE:
      return '无服务';
    case radio.RegState.REG_STATE_POWER_OFF:
      return '射频关闭';
    default:
      return '未知';
  }
}

export async function readCellular(): Promise<CellularSnapshot> {
  const snap = new CellularSnapshot();
  const slot = getSlotId();
  snap.slot = slot + 1;

  try {
    const tech: radio.NetworkRadioTech = await radio.getRadioTech(slot);
    snap.psTech = radioTechText(tech.psRadioTech);
    snap.csTech = radioTechText(tech.csRadioTech);
    snap.rat = snap.psTech;
  } catch (error) {
    snap.error = '制式读取失败';
  }

  try {
    const state: radio.NetworkState = await radio.getNetworkState(slot);
    snap.operator = state.longOperatorName.length > 0 ? state.longOperatorName : '—';
    snap.plmn = state.plmnNumeric.length > 0 ? state.plmnNumeric : '—';
    snap.roaming = state.isRoaming ? '漫游' : '本地';
    snap.regState = regStateText(state.regState);
    snap.nsaState = nsaStateText(state.nsaState);
    snap.ca = state.isCaActive ? '激活' : '未激活';
  } catch (error) {
    if (snap.error.length === 0) {
      snap.error = '网络状态读取失败';
    }
  }

  try {
    snap.nrSupported = radio.isNRSupported(slot) ? '支持' : '不支持';
  } catch (error) {
    snap.nrSupported = '未知';
  }

  try {
    const signals: Array<radio.SignalInformation> = radio.getSignalInformationSync(slot);
    const items: SignalItem[] = [];
    for (const sig of signals) {
      items.push(new SignalItem(networkTypeText(sig.signalType), sig.signalLevel, sig.dBm));
    }
    snap.signals = items;
  } catch (error) {
    if (snap.error.length === 0) {
      snap.error = '信号读取失败';
    }
  }

  snap.throughput = await sampleCellular();
  return snap;
}

export function wifiStandardText(value: wifiManager.WifiStandard): string {
  switch (value) {
    case wifiManager.WifiStandard.WIFI_STANDARD_11AX:
      return 'Wi-Fi 6 (802.11ax)';
    case wifiManager.WifiStandard.WIFI_STANDARD_11AC:
      return 'Wi-Fi 5 (802.11ac)';
    case wifiManager.WifiStandard.WIFI_STANDARD_11N:
      return 'Wi-Fi 4 (802.11n)';
    case wifiManager.WifiStandard.WIFI_STANDARD_11G:
      return '802.11g';
    case wifiManager.WifiStandard.WIFI_STANDARD_11B:
      return '802.11b';
    case wifiManager.WifiStandard.WIFI_STANDARD_11A:
      return '802.11a';
    case wifiManager.WifiStandard.WIFI_STANDARD_11AD:
      return '802.11ad';
    default:
      return '未协商 / 未知';
  }
}

export function wifiCategoryText(value: wifiManager.WifiCategory): string {
  switch (value) {
    case wifiManager.WifiCategory.WIFI7_PLUS:
      return 'Wi-Fi 7+';
    case wifiManager.WifiCategory.WIFI7:
      return 'Wi-Fi 7';
    case wifiManager.WifiCategory.WIFI6_PLUS:
      return 'Wi-Fi 6+';
    case wifiManager.WifiCategory.WIFI6:
      return 'Wi-Fi 6';
    case wifiManager.WifiCategory.DEFAULT:
      return 'Wi-Fi 5 及以下';
    default:
      return '未知';
  }
}

function channelWidthText(value: wifiManager.WifiChannelWidth): string {
  switch (value) {
    case wifiManager.WifiChannelWidth.WIDTH_20MHZ:
      return '20 MHz';
    case wifiManager.WifiChannelWidth.WIDTH_40MHZ:
      return '40 MHz';
    case wifiManager.WifiChannelWidth.WIDTH_80MHZ:
      return '80 MHz';
    case wifiManager.WifiChannelWidth.WIDTH_160MHZ:
      return '160 MHz';
    case wifiManager.WifiChannelWidth.WIDTH_80MHZ_PLUS:
      return '80+ MHz';
    default:
      return '—';
  }
}

function securityText(value: wifiManager.WifiSecurityType): string {
  switch (value) {
    case wifiManager.WifiSecurityType.WIFI_SEC_TYPE_SAE:
      return 'WPA3-SAE';
    case wifiManager.WifiSecurityType.WIFI_SEC_TYPE_PSK:
      return 'WPA/WPA2-PSK';
    case wifiManager.WifiSecurityType.WIFI_SEC_TYPE_EAP:
      return 'WPA-Enterprise';
    case wifiManager.WifiSecurityType.WIFI_SEC_TYPE_EAP_SUITE_B:
      return 'WPA3-Enterprise';
    case wifiManager.WifiSecurityType.WIFI_SEC_TYPE_OWE:
      return 'OWE';
    case wifiManager.WifiSecurityType.WIFI_SEC_TYPE_WAPI_PSK:
      return 'WAPI-PSK';
    case wifiManager.WifiSecurityType.WIFI_SEC_TYPE_WAPI_CERT:
      return 'WAPI-Cert';
    case wifiManager.WifiSecurityType.WIFI_SEC_TYPE_WEP:
      return 'WEP';
    case wifiManager.WifiSecurityType.WIFI_SEC_TYPE_OPEN:
      return '开放网络';
    default:
      return '未知';
  }
}

function bandText(band: number): string {
  if (band === 1) {
    return '2.4 GHz';
  }
  if (band === 2) {
    return '5 GHz';
  }
  if (band === 3) {
    return '6 GHz';
  }
  return '—';
}

/** 由中心频率换算 Wi-Fi 信道号，无法换算时返回 0 */
function channelOfFrequency(mhz: number): number {
  if (mhz >= 2412 && mhz <= 2472) {
    return Math.floor((mhz - 2407) / 5);
  }
  if (mhz === 2484) {
    return 14;
  }
  if (mhz >= 5000 && mhz <= 5895) {
    return Math.floor((mhz - 5000) / 5);
  }
  if (mhz >= 5955 && mhz <= 7115) {
    return Math.floor((mhz - 5950) / 5);
  }
  return 0;
}

export function ipToString(value: number): string {
  if (value === 0) {
    return '—';
  }
  return ((value >>> 24) & 0xff).toString() + '.' +
    ((value >>> 16) & 0xff).toString() + '.' +
    ((value >>> 8) & 0xff).toString() + '.' +
    (value & 0xff).toString();
}

function readWifiFeatures(): string[] {
  const ids: number[] = [0x0002, 0x8000000, 0x10000000, 0x0040, 0x0008, 0x0010];
  const names: string[] = ['5 GHz 频段', 'WPA3-Personal SAE', 'WPA3-Enterprise Suite-B',
    'Wi-Fi Aware', 'Wi-Fi Direct', 'Soft AP'];
  const result: string[] = [];
  for (let i = 0; i < ids.length; i++) {
    try {
      if (wifiManager.isFeatureSupported(ids[i])) {
        result.push(names[i]);
      }
    } catch (error) {
      // 部分特性在不支持的设备上会抛错，忽略即可。
    }
  }
  return result;
}

export async function readWifi(): Promise<WifiSnapshot> {
  const snap = new WifiSnapshot();

  try {
    snap.active = wifiManager.isWifiActive() ? '已开启' : '已关闭';
  } catch (error) {
    snap.active = '未知';
  }

  try {
    const info: wifiManager.WifiLinkedInfo = await wifiManager.getLinkedInfo();
    snap.connected = info.connState === wifiManager.ConnState.CONNECTED ? '已连接' : '未连接';
    snap.ssid = info.ssid.length > 0 ? info.ssid : '—';
    snap.bssid = info.bssid.length > 0 ? info.bssid : '—';
    snap.standard = wifiStandardText(info.wifiStandard);
    snap.category = wifiCategoryText(info.supportedWifiCategory);
    snap.band = bandText(info.band);
    snap.frequency = info.frequency;
    snap.channel = channelOfFrequency(info.frequency);
    snap.channelWidth = channelWidthText(info.channelWidth);
    snap.rssi = info.rssi;
    snap.linkSpeed = info.linkSpeed;
    snap.rxLinkSpeed = info.rxLinkSpeed;
    snap.maxRxLinkSpeed = info.maxSupportedRxLinkSpeed;
  } catch (error) {
    snap.error = '连接信息读取失败';
  }

  try {
    const ip: wifiManager.IpInfo = wifiManager.getIpInfo();
    snap.ip = ipToString(ip.ipAddress);
    snap.gateway = ipToString(ip.gateway);
    snap.netmask = ipToString(ip.netmask);
    snap.dns = ipToString(ip.primaryDns);
  } catch (error) {
    if (snap.error.length === 0) {
      snap.error = 'IP 信息读取失败';
    }
  }

  try {
    const scanned: Array<wifiManager.WifiScanInfo> = wifiManager.getScanInfoList();
    const items: ApItem[] = [];
    for (const ap of scanned) {
      if (ap.ssid.length > 0) {
        items.push(new ApItem(ap.ssid, ap.rssi, bandText(ap.band), ap.frequency,
          channelOfFrequency(ap.frequency), securityText(ap.securityType),
          wifiCategoryText(ap.supportedWifiCategory)));
      }
    }
    items.sort((a: ApItem, b: ApItem) => b.rssi - a.rssi);
    snap.scanAll = items;
    snap.apList = items.slice(0, 8);
  } catch (error) {
    if (snap.error.length === 0) {
      snap.error = '热点列表读取失败';
    }
  }

  snap.features = readWifiFeatures();
  snap.throughput = await sampleWifi();
  return snap;
}

function formatIpv4Int(value: number): string {
  if (value === 0 || !isFinite(value)) {
    return '—';
  }
  const unsigned: number = value >>> 0;
  return [
    unsigned & 0xFF,
    (unsigned >>> 8) & 0xFF,
    (unsigned >>> 16) & 0xFF,
    (unsigned >>> 24) & 0xFF
  ].join('.');
}

/** 识别当前默认网络路径与 IPv4 / IPv6 */
export async function readLinkInfo(cell: CellularSnapshot, wifi: WifiSnapshot,
  profile?: DeviceProfile): Promise<LinkInfo> {
  const info: LinkInfo = new LinkInfo();
  try {
    const net: connection.NetHandle = connection.getDefaultNetSync();
    const caps: connection.NetCapabilities = connection.getNetCapabilitiesSync(net);
    const bearers: Array<connection.NetBearType> = caps.bearerTypes;
    const kbps: number = caps.linkDownBandwidthKbps ?? 0;
    const reported: string = kbps > 0 ? '上报 ' + (kbps / 1000).toFixed(0) + ' Mbps' : '';

    if (bearers.includes(connection.NetBearType.BEARER_WIFI)) {
      info.transport = 'Wi-Fi';
      info.detail = [
        wifi.ssid !== '—' ? wifi.ssid : '',
        wifi.standard !== '—' ? wifi.standard : '',
        wifi.linkSpeed > 0 ? '协商 ' + wifi.linkSpeed.toString() + ' Mbps' : '',
        wifi.channel > 0 ? 'CH ' + wifi.channel.toString() : ''
      ].filter((part: string) => part.length > 0).join(' · ') || 'Wi-Fi';
      try {
        info.ipv4 = formatIpv4Int(wifiManager.getIpInfo().ipAddress);
        const ipv6: wifiManager.Ipv6Info = wifiManager.getIpv6Info();
        info.ipv6 = ipv6.globalIpv6Address || ipv6.linkIpv6Address || '—';
      } catch (err) {
        info.ipv4 = '—';
        info.ipv6 = '—';
      }
    } else if (bearers.includes(connection.NetBearType.BEARER_CELLULAR)) {
      info.transport = '蜂窝移动数据';
      if (profile !== undefined && profile.show5A) {
        info.detail = profile.fiveALabel(cell.operator) + ' · 5G/4G 智能优选';
      } else if (profile !== undefined && profile.apiRestricted) {
        info.detail = [cell.operator !== '—' ? cell.operator : '', '5G/4G 智能优选']
          .filter((part: string) => part.length > 0).join(' · ') || '移动数据';
      } else {
        info.detail = [cell.rat, cell.operator, cell.nsaState !== '—' ? cell.nsaState : '']
          .filter((part: string) => part.length > 0 && part !== '—').join(' · ') || '移动数据';
      }
      info.ipv4 = '—';
      info.ipv6 = '—';
    } else if (bearers.includes(connection.NetBearType.BEARER_ETHERNET)) {
      info.transport = '以太网 / USB 共享';
      info.detail = reported.length > 0 ? reported : 'USB 2.0 · 480 Mbps（总线规格）';
      info.ipv4 = '—';
      info.ipv6 = '—';
    } else if (bearers.includes(connection.NetBearType.BEARER_BLUETOOTH)) {
      info.transport = '蓝牙网络共享';
      info.detail = reported.length > 0 ? reported : '蓝牙 PAN';
      info.ipv4 = '—';
      info.ipv6 = '—';
    } else if (bearers.includes(connection.NetBearType.BEARER_VPN)) {
      info.transport = 'VPN';
      info.detail = reported.length > 0 ? reported : '虚拟专用网络';
      info.ipv4 = '—';
      info.ipv6 = '—';
    } else {
      info.transport = '其他网络';
      info.detail = reported.length > 0 ? reported : '—';
      info.ipv4 = '—';
      info.ipv6 = '—';
    }
  } catch (error) {
    info.transport = '未知';
    info.detail = '—';
  }
  return info;
}
