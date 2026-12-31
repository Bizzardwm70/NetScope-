export const DEFAULT_DOWNLOAD_URL: string = 'https://speed.cloudflare.com/__down?bytes=100000000';
export const DEFAULT_UPLOAD_URL: string = 'https://speed.cloudflare.com/__up';

export class SpeedConfig {
  durationSec: number = 0;
  limitMb: number = 0;
  mode: string = 'both';
  connections: number = 1;
  downloadUrl: string = DEFAULT_DOWNLOAD_URL;
  uploadUrl: string = DEFAULT_UPLOAD_URL;
  errors: string[] = [];

  get limitBytes(): number {
    return this.limitMb * 1024 * 1024;
  }

  get unlimited(): boolean {
    return this.durationSec <= 0 && this.limitMb <= 0;
  }
}

export class SpeedResult {
  phase: string = 'idle';
  downMbps: number = 0;
  upMbps: number = 0;
  downBytes: number = 0;
  upBytes: number = 0;
  elapsedSec: number = 0;
  error: string = '';
}

export class TrendPoint {
  downMbps: number;
  upMbps: number;

  constructor(downMbps: number, upMbps: number) {
    this.downMbps = downMbps;
    this.upMbps = upMbps;
  }
}

export function buildConf(config: SpeedConfig): string {
  return [
    '# NetScope 测速配置',
    '# seconds=0 / limit_mb=0 表示无限制',
    'seconds=' + config.durationSec.toString(),
    'limit_mb=' + config.limitMb.toString(),
    'mode=' + config.mode,
    'connections=' + config.connections.toString(),
    'download_url=' + config.downloadUrl,
    'upload_url=' + config.uploadUrl
  ].join('\n');
}

export function parseConf(text: string): SpeedConfig {
  const config: SpeedConfig = new SpeedConfig();
  const values: Map<string, string> = new Map<string, string>();
  const lines: string[] = text.split(/\r?\n/);
  for (let i: number = 0; i < lines.length; i++) {
    let line: string = lines[i];
    const hash: number = line.indexOf('#');
    const semi: number = line.indexOf(';');
    if (hash >= 0) {
      line = line.substring(0, hash);
    }
    if (semi >= 0) {
      line = line.substring(0, semi);
    }
    line = line.trim();
    if (line.length === 0 || line.startsWith('[')) {
      continue;
    }
    const pos: number = line.search(/[=:]/);
    if (pos < 0) {
      config.errors.push('第 ' + (i + 1).toString() + ' 行格式错误：' + line);
      continue;
    }
    const key: string = line.substring(0, pos).trim().toLowerCase().replace(/[\s_-]/g, '');
    let value: string = line.substring(pos + 1).trim();
    if (value.startsWith('"') && value.endsWith('"')) {
      value = value.substring(1, value.length - 1);
    }
    values.set(key, value);
  }

  const intValue = (keys: string[]): number | null => {
    for (const key of keys) {
      const raw: string | undefined = values.get(key);
      if (raw === undefined) {
        continue;
      }
      const n: number = Number(raw);
      if (!isFinite(n) || Math.floor(n) !== n || n < 0) {
        config.errors.push(key + ' 需要非负整数：' + raw);
        return null;
      }
      return n;
    }
    return null;
  };

  config.durationSec = intValue(['seconds', 'duration', 'durationsec', 'time', 'testseconds']) ?? 0;
  config.limitMb = intValue(['limitmb', 'datalimitmb', 'maxmb', 'trafficlimitmb', 'mb']) ?? 0;
  const unlimited: string | undefined = values.get('unlimited');
  if (unlimited !== undefined && ['true', '1', 'yes', 'on'].includes(unlimited.toLowerCase())) {
    config.durationSec = 0;
    config.limitMb = 0;
  }
  if (config.durationSec > 600) {
    config.durationSec = 600;
    config.errors.push('测速时长上限 600 秒');
  }
  if (config.limitMb > 100000) {
    config.limitMb = 100000;
    config.errors.push('流量上限 100000 MB');
  }

  const mode: string = (values.get('mode') ?? values.get('testmode') ?? 'both').toLowerCase();
  if (mode === 'download' || mode === 'upload' || mode === 'both') {
    config.mode = mode;
  } else {
    config.errors.push('mode 应为 download / upload / both');
  }
  config.connections = intValue(['connections', 'threads', 'concurrency']) ?? 1;
  if (config.connections < 1 || config.connections > 4) {
    config.errors.push('connections 范围 1~4');
    config.connections = 1;
  }

  const base: string = values.get('server') ?? values.get('url') ?? '';
  const baseClean: string = base.replace(/\/+$/, '');
  config.downloadUrl = values.get('downloadurl') ?? values.get('downurl') ??
    (baseClean.length > 0 ? baseClean + '/__down?bytes=100000000' : DEFAULT_DOWNLOAD_URL);
  config.uploadUrl = values.get('uploadurl') ?? values.get('upurl') ??
    (baseClean.length > 0 ? baseClean + '/__up' : DEFAULT_UPLOAD_URL);
  if (!config.downloadUrl.startsWith('http://') && !config.downloadUrl.startsWith('https://')) {
    config.errors.push('download_url 需以 http(s):// 开头');
    config.downloadUrl = DEFAULT_DOWNLOAD_URL;
  }
  if (!config.uploadUrl.startsWith('http://') && !config.uploadUrl.startsWith('https://')) {
    config.errors.push('upload_url 需以 http(s):// 开头');
    config.uploadUrl = DEFAULT_UPLOAD_URL;
  }
  return config;
}
