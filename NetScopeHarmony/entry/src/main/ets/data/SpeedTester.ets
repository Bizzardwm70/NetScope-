import { http } from '@kit.NetworkKit';
import { SpeedConfig, SpeedResult } from './SpeedConfig';

/** 基于 @ohos.net.http 流式下载 / 分块上传的真实测速器 */
export class HarmonySpeedTester {
  private config: SpeedConfig;
  private onState: (result: SpeedResult) => void;
  private onSample: (downMbps: number, upMbps: number) => void;
  private stopped: boolean = false;
  private downBytes: number = 0;
  private upBytes: number = 0;
  private startedAt: number = 0;
  private lastDown: number = 0;
  private lastUp: number = 0;
  private lastTick: number = 0;
  private phase: string = 'idle';
  private timerId: number = -1;
  private activeReq: http.HttpRequest | null = null;

  constructor(
    config: SpeedConfig,
    onState: (result: SpeedResult) => void,
    onSample: (downMbps: number, upMbps: number) => void
  ) {
    this.config = config;
    this.onState = onState;
    this.onSample = onSample;
  }

  start(): void {
    this.startedAt = Date.now();
    this.lastTick = this.startedAt;
    this.timerId = setInterval(() => {
      const now: number = Date.now();
      const seconds: number = Math.max((now - this.lastTick) / 1000, 0.01);
      const down: number = Math.max((this.downBytes - this.lastDown) * 8 / seconds / 1000000, 0);
      const up: number = Math.max((this.upBytes - this.lastUp) * 8 / seconds / 1000000, 0);
      this.lastDown = this.downBytes;
      this.lastUp = this.upBytes;
      this.lastTick = now;
      this.onSample(down, up);
      this.emit(down, up);
    }, 250);
    void this.run();
  }

  stop(): void {
    if (this.stopped) {
      return;
    }
    this.stopped = true;
    this.destroyActive();
    this.finish('stopped', '');
  }

  private destroyActive(): void {
    if (this.activeReq !== null) {
      try {
        this.activeReq.destroy();
      } catch (err) {
      }
      this.activeReq = null;
    }
  }

  private limitReached(): boolean {
    return this.config.limitMb > 0 && (this.downBytes + this.upBytes) >= this.config.limitBytes;
  }

  private durationReached(): boolean {
    return this.config.durationSec > 0 &&
      (Date.now() - this.startedAt) / 1000 >= this.config.durationSec;
  }

  private shouldContinue(): boolean {
    return !this.stopped && !this.limitReached() && !this.durationReached();
  }

  private async run(): Promise<void> {
    let failure: string = '';
    try {
      if (this.config.mode !== 'upload') {
        this.phase = 'download';
        await this.runDownload();
      }
      if (this.shouldContinue() && this.config.mode !== 'download') {
        this.phase = 'upload';
        await this.runUpload();
      }
    } catch (error) {
      if (!this.stopped) {
        failure = error instanceof Error ? error.message : '测速失败';
      }
    }
    this.finish(failure.length > 0 ? 'error' : (this.stopped ? 'stopped' : 'finished'), failure);
  }

  private async runDownload(): Promise<void> {
    while (this.shouldContinue()) {
      const req: http.HttpRequest = http.createHttp();
      this.activeReq = req;
      let finished: boolean = false;
      req.on('dataReceive', (data: ArrayBuffer) => {
        this.downBytes += data.byteLength;
        if (!this.shouldContinue()) {
          finished = true;
          try {
            req.destroy();
          } catch (err) {
          }
        }
      });
      req.on('dataEnd', () => {
        finished = true;
      });
      try {
        await req.requestInStream(this.config.downloadUrl, {
          method: http.RequestMethod.GET,
          header: { 'Accept-Encoding': 'identity', 'User-Agent': 'NetScope/1.2' },
          connectTimeout: 10000,
          readTimeout: 10000
        });
      } catch (error) {
        if (!this.stopped && !finished) {
          throw new Error(error instanceof Error ? error.message : '下载测速失败');
        }
      } finally {
        try {
          req.off('dataReceive');
        } catch (err) {
        }
        try {
          req.off('dataEnd');
        } catch (err) {
        }
        try {
          req.destroy();
        } catch (err) {
        }
        if (this.activeReq === req) {
          this.activeReq = null;
        }
      }
    }
  }

  private async runUpload(): Promise<void> {
    const chunkSize: number = 262144;
    const payload: ArrayBuffer = new ArrayBuffer(chunkSize);
    while (this.shouldContinue()) {
      const req: http.HttpRequest = http.createHttp();
      this.activeReq = req;
      try {
        await req.request(this.config.uploadUrl, {
          method: http.RequestMethod.POST,
          extraData: payload,
          header: { 'Content-Type': 'application/octet-stream', 'User-Agent': 'NetScope/1.2' },
          connectTimeout: 10000,
          readTimeout: 15000
        });
        this.upBytes += chunkSize;
      } catch (error) {
        if (!this.stopped) {
          throw new Error(error instanceof Error ? error.message : '上传测速失败');
        }
      } finally {
        try {
          req.destroy();
        } catch (err) {
        }
        if (this.activeReq === req) {
          this.activeReq = null;
        }
      }
    }
  }

  private emit(down: number, up: number): void {
    const result: SpeedResult = new SpeedResult();
    result.phase = this.phase;
    result.downMbps = down;
    result.upMbps = up;
    result.downBytes = this.downBytes;
    result.upBytes = this.upBytes;
    result.elapsedSec = (Date.now() - this.startedAt) / 1000;
    this.onState(result);
  }

  private finish(phase: string, error: string): void {
    if (this.timerId >= 0) {
      clearInterval(this.timerId);
      this.timerId = -1;
    }
    const result: SpeedResult = new SpeedResult();
    result.phase = phase;
    result.downBytes = this.downBytes;
    result.upBytes = this.upBytes;
    result.elapsedSec = (Date.now() - this.startedAt) / 1000;
    result.error = error;
    this.onState(result);
  }
}
