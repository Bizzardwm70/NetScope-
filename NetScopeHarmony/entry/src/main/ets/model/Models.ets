export class SignalItem {
  type: string;
  level: number;
  dbm: number;

  constructor(type: string, level: number, dbm: number) {
    this.type = type;
    this.level = level;
    this.dbm = dbm;
  }
}

export class Throughput {
  downMbps: number;
  upMbps: number;

  constructor(downMbps: number, upMbps: number) {
    this.downMbps = downMbps;
    this.upMbps = upMbps;
  }
}

export class CellularSnapshot {
  slot: number = 0;
  rat: string = '—';
  psTech: string = '—';
  csTech: string = '—';
  operator: string = '—';
  plmn: string = '—';
  roaming: string = '—';
  regState: string = '—';
  nsaState: string = '—';
  ca: string = '—';
  nrSupported: string = '—';
  signals: SignalItem[] = [];
  throughput: Throughput = new Throughput(0, 0);
  error: string = '';
}

export class ApItem {
  ssid: string;
  rssi: number;
  band: string;
  frequency: number;
  channel: number;
  security: string;
  category: string;

  constructor(ssid: string, rssi: number, band: string, frequency: number,
    channel: number, security: string, category: string) {
    this.ssid = ssid;
    this.rssi = rssi;
    this.band = band;
    this.frequency = frequency;
    this.channel = channel;
    this.security = security;
    this.category = category;
  }
}

export class WifiSnapshot {
  active: string = '—';
  connected: string = '—';
  ssid: string = '—';
  bssid: string = '—';
  standard: string = '—';
  category: string = '—';
  band: string = '—';
  frequency: number = 0;
  channel: number = 0;
  channelWidth: string = '—';
  rssi: number = 0;
  linkSpeed: number = 0;
  rxLinkSpeed: number = 0;
  maxRxLinkSpeed: number = 0;
  ip: string = '—';
  gateway: string = '—';
  netmask: string = '—';
  dns: string = '—';
  features: string[] = [];
  apList: ApItem[] = [];
  /** 全量扫描结果，用于信道强度图；apList 仅展示最强的 8 个 */
  scanAll: ApItem[] = [];
  throughput: Throughput = new Throughput(0, 0);
  error: string = '';
}

export class LinkInfo {
  transport: string = '—';
  detail: string = '—';
  ipv4: string = '—';
  ipv6: string = '—';
}

export class BandResult {
  arfcn: number = 0;
  frequencyMhz: number = 0;
  bandName: string = '—';
  range: string = '—';
  duplex: string = '—';
  valid: boolean = false;
}
