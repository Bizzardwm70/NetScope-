import { CellularSnapshot, WifiSnapshot, SignalItem, ApItem, BandResult, Throughput, LinkInfo } from '../model/Models';
import { readCellular, readWifi, readLinkInfo } from '../data/NetworkService';
import { resolveNrArfcn, formatMhz } from '../data/BandTables';
import { SpeedConfig, SpeedResult, TrendPoint, buildConf, parseConf } from '../data/SpeedConfig';
import { HarmonySpeedTester } from '../data/SpeedTester';
import { DeviceProfile, FIVE_A_NOTE, API_NOTICE } from '../data/DeviceProfile';
import { fileIo, picker } from '@kit.CoreFileKit';
import { util } from '@kit.ArkTS';
import {
  gradeRsrp, gradeRsrq, gradeSinr, gradeRssi, gradeWifiRssi,
  gradeColor, gradeLabel, gradeBg, buildChannelItems, ChannelBarItem
} from '../data/SignalGrade';

interface ProtocolInfo {
  title: string;
  badge: string;
  color: string;
  summary: string;
  points: string[];
}

@Entry
@Component
struct Index {
  @State private currentTab: number = 2;
  @State private profile: DeviceProfile = DeviceProfile.detect();
  @State private cell: CellularSnapshot = new CellularSnapshot();
  @State private wifi: WifiSnapshot = new WifiSnapshot();
  @State private lastUpdate: string = '尚未刷新';
  @State private arfcnInput: string = '';
  @State private bandResult: BandResult = new BandResult();
  @State private rsrpInput: string = '';
  @State private rsrqInput: string = '';
  @State private sinrInput: string = '';
  @State private link: LinkInfo = new LinkInfo();
  @State private speedConfig: SpeedConfig = new SpeedConfig();
  @State private speedResult: SpeedResult = new SpeedResult();
  @State private trend: TrendPoint[] = [];
  @State private confText: string = buildConf(new SpeedConfig());
  @State private confError: string = '';
  @State private configTab: number = 0;
  @State private customSeconds: string = '';
  @State private customMb: string = '';
  @State private showServer: boolean = false;

  private timerId: number = -1;
  private trendTimerId: number = -1;
  private refreshing: boolean = false;
  private tester: HarmonySpeedTester | null = null;

  private numberOrZero(text: string): number {
    const value: number = Number(text);
    return isFinite(value) ? value : 0;
  }

  private buildBars(): ChannelBarItem[] {
    return buildChannelItems(this.wifi.scanAll, this.wifi.channel);
  }

  private barsFor(band: string): ChannelBarItem[] {
    return this.buildBars().filter((bar: ChannelBarItem) => bar.band === band);
  }

  @Builder
  gradeBadge(text: string, grade: string) {
    Text(text)
      .fontSize(10)
      .fontColor(gradeColor(grade))
      .backgroundColor(gradeBg(grade))
      .padding({ left: 7, right: 7, top: 2, bottom: 2 })
      .borderRadius(5)
      .margin({ left: 6 })
  }

  @Builder
  signalLegend() {
    Row() {
      this.gradeBadge('强', 'strong')
      this.gradeBadge('中', 'medium')
      this.gradeBadge('弱', 'weak')
    }
    .width('100%')
    .margin({ top: 6, bottom: 4 })
  }

  @Builder
  channelBar(bar: ChannelBarItem) {
    Column() {
      Text(bar.rssi.toString()).fontSize(9).fontColor(bar.color)
      Column()
        .width(22)
        .height(bar.height)
        .backgroundColor(bar.color)
        .borderRadius({ topLeft: 4, topRight: 4 })
        .border(bar.current ? { width: 1, color: '#0A59F7' } : { width: 0, color: '#FFFFFF' })
      Text(bar.channel.toString())
        .fontSize(9)
        .fontColor(bar.current ? '#0A59F7' : '#64748B')
    }
    .margin({ right: 6 })
    .justifyContent(FlexAlign.End)
  }

  private protocols: ProtocolInfo[] = [
    {
      title: '5G NR',
      badge: '第五代',
      color: '#0A59F7',
      summary: '新空口（NR）+ 5G 核心网，支持 SA 独立组网与 NSA/EN-DC 双连接。',
      points: [
        'OFDM 可变子载波间隔：15/30/60/120/240 kHz',
        'FR1 Sub-6G 与 FR2 毫米波，单载波最高 100/400 MHz',
        '大规模天线阵列 Massive MIMO、波束赋形',
        '256QAM、网络切片、URLLC / eMBB / mMTC',
        '国内主流频段：n1 / n3 / n28 / n41 / n78 / n79'
      ]
    },
    {
      title: '4G LTE',
      badge: '第四代',
      color: '#2F7DFF',
      summary: '全 IP 扁平化 EPC 核心网，下行 OFDMA、上行 SC-FDMA。',
      points: [
        '单载波 20 MHz，支持载波聚合 CA 与双连接',
        '64QAM / 256QAM，MIMO 多流',
        'VoLTE 语音、CSFB 回落到 2G/3G',
        'FDD 与 TDD 双工，国内常见 Band 1/3/5/7/8/20/38/39/40/41'
      ]
    },
    {
      title: '3G',
      badge: '第三代',
      color: '#7C3AED',
      summary: 'WCDMA / TD-SCDMA / CDMA2000，码分多址，开启移动多媒体时代。',
      points: [
        'WCDMA：5 MHz 带宽，DS-CDMA，HSPA/HSPA+ 可达 42 Mbps 下行',
        'TD-SCDMA：中国主导的 TDD 标准，1.6 MHz 带宽',
        'CDMA2000 1x / EV-DO：北美与中国电信网络',
        '核心网从电路域语音逐步演进到分组域数据'
      ]
    },
    {
      title: '代际演进关系',
      badge: '路线',
      color: '#64748B',
      summary: '5G 并不是简单替代 4G，NSA 阶段以 LTE 为锚点，SA 才完整接入 5GC。',
      points: [
        '2G GSM/CDMA → 3G WCDMA/TD-SCDMA/EV-DO → 4G LTE → 5G NR',
        'NSA：LTE 锚点 + NR 辅载波，核心网仍是 EPC',
        'SA：NR 直接接入 5GC，支持网络切片与低时延',
        'VoNR 继承 VoLTE，5G 语音最终走向全 IP 化'
      ]
    }
  ];

  aboutToAppear() {
    this.refresh();
    this.timerId = setInterval(() => {
      this.refresh();
    }, 2000);
    this.trendTimerId = setInterval(() => {
      this.sampleTrend();
    }, 1000);
  }

  aboutToDisappear() {
    this.stopSpeedTest();
    if (this.timerId >= 0) {
      clearInterval(this.timerId);
      this.timerId = -1;
    }
    if (this.trendTimerId >= 0) {
      clearInterval(this.trendTimerId);
      this.trendTimerId = -1;
    }
  }

  async refresh(): Promise<void> {
    if (this.refreshing) {
      return;
    }
    this.refreshing = true;
    try {
      const cell = await readCellular();
      this.cell = cell;
      const wifi = await readWifi();
      this.wifi = wifi;
      this.link = await readLinkInfo(cell, wifi, this.profile);
      this.lastUpdate = new Date().toLocaleTimeString();
    } finally {
      this.refreshing = false;
    }
  }

  private sampleTrend(): void {
    if (this.tester !== null) {
      return;
    }
    const isCell: boolean = this.link.transport === '蜂窝移动数据';
    const down: number = isCell ? this.cell.throughput.downMbps : this.wifi.throughput.downMbps;
    const up: number = isCell ? this.cell.throughput.upMbps : this.wifi.throughput.upMbps;
    const next: TrendPoint[] = this.trend.concat([new TrendPoint(down, up)]);
    this.trend = next.length > 30 ? next.slice(next.length - 30) : next;
  }

  private onSpeedSample(down: number, up: number): void {
    const next: TrendPoint[] = this.trend.concat([new TrendPoint(down, up)]);
    this.trend = next.length > 30 ? next.slice(next.length - 30) : next;
  }

  private applyConfig(config: SpeedConfig): void {
    this.stopSpeedTest();
    this.speedConfig = config;
    this.confText = buildConf(config);
    this.confError = config.errors.join('\n');
  }

  private applyConfText(text: string): void {
    const parsed: SpeedConfig = parseConf(text);
    if (parsed.errors.length === 0) {
      this.applyConfig(parsed);
      this.confError = '';
    } else {
      this.confError = parsed.errors.join('\n');
    }
  }

  private startSpeedTest(): void {
    this.stopSpeedTest();
    this.trend = [];
    const result: SpeedResult = new SpeedResult();
    result.phase = 'download';
    this.speedResult = result;
    this.tester = new HarmonySpeedTester(
      this.speedConfig,
      (state: SpeedResult) => { this.speedResult = state; },
      (down: number, up: number) => { this.onSpeedSample(down, up); }
    );
    this.tester.start();
  }

  private stopSpeedTest(): void {
    if (this.tester !== null) {
      this.tester.stop();
      this.tester = null;
    }
  }

  private async importConfFile(): Promise<void> {
    try {
      const documentPicker: picker.DocumentViewPicker = new picker.DocumentViewPicker();
      const options: picker.DocumentSelectOptions = new picker.DocumentSelectOptions();
      options.fileSuffixFilters = ['.conf', '.txt'];
      const uris: Array<string> = await documentPicker.select(options);
      if (uris.length > 0) {
        const file: fileIo.File = fileIo.openSync(uris[0], fileIo.OpenMode.READ_ONLY);
        const buffer: ArrayBuffer = new ArrayBuffer(65536);
        const length: number = fileIo.readSync(file.fd, buffer);
        fileIo.closeSync(file.fd);
        const decoder: util.TextDecoder = util.TextDecoder.create('utf-8');
        const text: string = decoder.decodeToString(new Uint8Array(buffer, 0, length));
        this.confText = text;
        this.applyConfText(text);
      }
    } catch (error) {
      this.confError = '读取 CONF 文件失败';
    }
  }

  calculateArfcn() {
    const value: number = Number(this.arfcnInput);
    if (this.arfcnInput.length === 0 || Math.floor(value) !== value || value < 0 || value > 3279165) {
      const invalid = new BandResult();
      invalid.bandName = '请输入 0 - 3279165 之间的整数';
      this.bandResult = invalid;
      return;
    }
    this.bandResult = resolveNrArfcn(value);
  }

  @Builder
  infoRow(label: string, value: string) {
    Row() {
      Text(label)
        .fontSize(13)
        .fontColor('#64748B')
        .width('38%')
      Text(value)
        .fontSize(13)
        .fontColor('#182230')
        .fontWeight(FontWeight.Medium)
        .layoutWeight(1)
        .textAlign(TextAlign.End)
        .maxLines(2)
        .textOverflow({ overflow: TextOverflow.Ellipsis })
    }
    .width('100%')
    .padding({ top: 6, bottom: 6 })
  }

  @Builder
  card(title: string, subtitle: string) {
    Column() {
      Row() {
        Column() {
          Text(title)
            .fontSize(15)
            .fontWeight(FontWeight.Bold)
            .fontColor('#182230')
        }
        .alignItems(HorizontalAlign.Start)
        .layoutWeight(1)
      }
      .width('100%')
      .margin({ bottom: 6 })
      Divider().color('#E2E8F0').height(1)
    }
    .width('100%')
    .padding({ left: 14, right: 14, top: 12, bottom: 8 })
    .backgroundColor('#FFFFFF')
    .borderRadius(12)
    .margin({ bottom: 12 })
  }

  @Builder
  speedRow(throughput: Throughput) {
    Row() {
      Column() {
        Text(throughput.downMbps.toFixed(1))
          .fontSize(26)
          .fontWeight(FontWeight.Bold)
          .fontColor('#0A59F7')
        Text('下行 Mbps').fontSize(11).fontColor('#94A3B8')
      }
      .layoutWeight(1)
      .alignItems(HorizontalAlign.Center)

      Column() {
        Text(throughput.upMbps.toFixed(1))
          .fontSize(26)
          .fontWeight(FontWeight.Bold)
          .fontColor('#7C3AED')
        Text('上行 Mbps').fontSize(11).fontColor('#94A3B8')
      }
      .layoutWeight(1)
      .alignItems(HorizontalAlign.Center)
    }
    .width('100%')
    .padding({ top: 10, bottom: 10 })
  }

  @Builder
  cellularView() {
    Scroll() {
      Column() {
        if (this.profile.show5A) {
          Column() {
            Text(this.profile.fiveALabel(this.cell.operator))
              .fontSize(24)
              .fontWeight(FontWeight.Bold)
              .fontColor('#0A59F7')
            Text(FIVE_A_NOTE)
              .fontSize(12)
              .fontColor('#64748B')
              .margin({ top: 3 })
          }
          .width('100%')
          .padding({ left: 14, right: 14, top: 12, bottom: 10 })
          .backgroundColor('#FFFFFF')
          .borderRadius(12)
          .margin({ bottom: 12 })
        }
        if (this.profile.apiRestricted) {
          Column() {
            Text('系统 API 限制')
              .fontSize(14)
              .fontWeight(FontWeight.Bold)
              .fontColor('#0A59F7')
            Text(API_NOTICE)
              .fontSize(11)
              .fontColor('#64748B')
              .lineHeight(17)
              .margin({ top: 4 })
            if (this.profile.isHarmonyNext) {
              Text('当前运行于纯血鸿蒙原生环境')
                .fontSize(10)
                .fontColor('#94A3B8')
                .margin({ top: 3 })
            }
          }
          .width('100%')
          .padding({ left: 14, right: 14, top: 10, bottom: 10 })
          .backgroundColor('#FFFFFF')
          .borderRadius(12)
          .margin({ bottom: 12 })
        }
        this.card('当前蜂窝网络', '数据卡槽 ' + this.cell.slot.toString() + ' · 每秒刷新')
        Column() {
          this.infoRow('数据制式 PS', this.cell.psTech)
          this.infoRow('语音制式 CS', this.cell.csTech)
          this.infoRow('运营商', this.cell.operator)
          this.infoRow('PLMN', this.cell.plmn)
          this.infoRow('注册状态', this.cell.regState)
          this.infoRow('漫游状态', this.cell.roaming)
          this.infoRow('5G 能力', this.cell.nrSupported)
          this.infoRow('NSA / SA 状态', this.cell.nsaState)
          this.infoRow('载波聚合', this.cell.ca)
          if (this.cell.error.length > 0) {
            Text(this.cell.error).fontSize(11).fontColor('#EF4444').margin({ top: 4 })
          }
          this.speedRow(this.cell.throughput)
        }
        .width('100%')
        .padding({ left: 14, right: 14, bottom: 12 })
        .backgroundColor('#FFFFFF')
        .borderRadius(12)
        .margin({ bottom: 12 })

        this.card('各制式信号', '同一卡槽可能同时上报 LTE 与 NR 信号 · 绿强 / 黄中 / 红弱')
        Column() {
          ForEach(this.cell.signals, (item: SignalItem) => {
            Row() {
              Text(item.type).fontSize(13).fontColor('#182230').layoutWeight(1)
              Text('格数 ' + item.level.toString()).fontSize(12).fontColor('#64748B').margin({ right: 10 })
              Text(item.dbm.toString() + ' dBm')
                .fontSize(12)
                .fontColor(gradeColor(gradeRssi(item.dbm)))
                .fontWeight(FontWeight.Medium)
                .margin({ right: 8 })
              this.gradeBadge(gradeLabel(gradeRssi(item.dbm)), gradeRssi(item.dbm))
            }
            .width('100%')
            .padding({ top: 7, bottom: 7 })
          }, (item: SignalItem) => item.type)
          if (this.cell.signals.length === 0) {
            Text('暂无信号数据，请确认已插入 SIM 卡').fontSize(12).fontColor('#94A3B8')
          }
          Divider().color('#E2E8F0').height(1).margin({ top: 6, bottom: 4 })
          this.signalLegend()
        }
        .width('100%')
        .padding({ left: 14, right: 14, bottom: 10 })
        .backgroundColor('#FFFFFF')
        .borderRadius(12)
        .margin({ bottom: 12 })

        this.card('信号参数手动评估', '')
        Column() {
          Row() {
            Text('RSRP').fontSize(13).fontColor('#64748B').width(52)
            TextInput({ placeholder: '如 -95', text: this.rsrpInput })
              .fontSize(13)
              .layoutWeight(1)
              .height(36)
              .backgroundColor('#F8FAFC')
              .onChange((value: string) => { this.rsrpInput = value; })
            Text('dBm').fontSize(11).fontColor('#94A3B8').margin({ left: 6 })
            this.gradeBadge(gradeLabel(gradeRsrp(this.numberOrZero(this.rsrpInput))),
              gradeRsrp(this.numberOrZero(this.rsrpInput)))
          }
          .width('100%')
          .margin({ bottom: 6 })

          Row() {
            Text('RSRQ').fontSize(13).fontColor('#64748B').width(52)
            TextInput({ placeholder: '如 -12', text: this.rsrqInput })
              .fontSize(13)
              .layoutWeight(1)
              .height(36)
              .backgroundColor('#F8FAFC')
              .onChange((value: string) => { this.rsrqInput = value; })
            Text('dB').fontSize(11).fontColor('#94A3B8').margin({ left: 6 })
            this.gradeBadge(gradeLabel(gradeRsrq(this.numberOrZero(this.rsrqInput))),
              gradeRsrq(this.numberOrZero(this.rsrqInput)))
          }
          .width('100%')
          .margin({ bottom: 6 })

          Row() {
            Text('SINR').fontSize(13).fontColor('#64748B').width(52)
            TextInput({ placeholder: '如 8', text: this.sinrInput })
              .fontSize(13)
              .layoutWeight(1)
              .height(36)
              .backgroundColor('#F8FAFC')
              .onChange((value: string) => { this.sinrInput = value; })
            Text('dB').fontSize(11).fontColor('#94A3B8').margin({ left: 6 })
            this.gradeBadge(gradeLabel(gradeSinr(this.numberOrZero(this.sinrInput))),
              gradeSinr(this.numberOrZero(this.sinrInput)))
          }
          .width('100%')

        }
        .width('100%')
        .padding({ left: 14, right: 14, bottom: 12 })
        .backgroundColor('#FFFFFF')
        .borderRadius(12)
        .margin({ bottom: 12 })

        this.card('5G 频段推算', '')
        Column() {
          Row() {
            TextInput({ placeholder: '输入 NR-ARFCN，如 627840', text: this.arfcnInput })
              .fontSize(13)
              .layoutWeight(1)
              .height(40)
              .backgroundColor('#F8FAFC')
              .onChange((value: string) => {
                this.arfcnInput = value;
              })
            Button('推算')
              .fontSize(13)
              .height(40)
              .margin({ left: 8 })
              .backgroundColor('#0A59F7')
              .onClick(() => {
                this.calculateArfcn();
              })
          }
          .width('100%')

          if (this.arfcnInput.length > 0 || this.bandResult.arfcn > 0) {
            Column() {
              this.infoRow('频段号', this.bandResult.bandName)
              this.infoRow('下行频率', formatMhz(this.bandResult.frequencyMhz))
              this.infoRow('频段范围', this.bandResult.range)
              this.infoRow('双工方式', this.bandResult.duplex.length > 0 ? this.bandResult.duplex : '—')
            }
            .width('100%')
            .margin({ top: 8 })
          }
        }
        .width('100%')
        .padding({ left: 14, right: 14, bottom: 12 })
        .backgroundColor('#FFFFFF')
        .borderRadius(12)
        .margin({ bottom: 12 })
      }
      .width('100%')
      .padding({ left: 14, right: 14, top: 14, bottom: 24 })
    }
    .width('100%')
    .height('100%')
    .scrollBar(BarState.Auto)
  }

  @Builder
  wifiView() {
    Scroll() {
      Column() {
        this.card('当前 Wi-Fi 连接', 'Wi-Fi ' + this.wifi.active + ' · ' + this.wifi.connected)
        Column() {
          this.infoRow('SSID', this.wifi.ssid)
          this.infoRow('协商协议', this.wifi.standard)
          this.infoRow('AP 最高级别', this.wifi.category)
          this.infoRow('频段', this.wifi.band)
          this.infoRow('频率', this.wifi.frequency > 0 ? this.wifi.frequency.toString() + ' MHz' : '—')
          this.infoRow('信道带宽', this.wifi.channelWidth)
          this.infoRow('信道号', this.wifi.channel > 0 ? 'CH ' + this.wifi.channel.toString() : '—')
          Row() {
            Text('信号强度').fontSize(13).fontColor('#64748B').width('38%')
            Text(this.wifi.rssi !== 0 ? this.wifi.rssi.toString() + ' dBm' : '—')
              .fontSize(13)
              .fontColor(gradeColor(gradeWifiRssi(this.wifi.rssi)))
              .fontWeight(FontWeight.Medium)
              .layoutWeight(1)
              .textAlign(TextAlign.End)
            this.gradeBadge(gradeLabel(gradeWifiRssi(this.wifi.rssi)),
              gradeWifiRssi(this.wifi.rssi))
          }
          .width('100%')
          .padding({ top: 6, bottom: 6 })
          this.infoRow('协商上行速率', this.wifi.linkSpeed > 0 ? this.wifi.linkSpeed.toString() + ' Mbps' : '—')
          this.infoRow('协商下行速率', this.wifi.rxLinkSpeed > 0 ? this.wifi.rxLinkSpeed.toString() + ' Mbps' : '—')
          this.infoRow('AP 最大下行速率',
            this.wifi.maxRxLinkSpeed > 0 ? this.wifi.maxRxLinkSpeed.toString() + ' Mbps' : '—')
          this.speedRow(this.wifi.throughput)
          if (this.wifi.error.length > 0) {
            Text(this.wifi.error).fontSize(11).fontColor('#EF4444').margin({ top: 4 })
          }
        }
        .width('100%')
        .padding({ left: 14, right: 14, bottom: 12 })
        .backgroundColor('#FFFFFF')
        .borderRadius(12)
        .margin({ bottom: 12 })

        this.card('本机 Wi-Fi 能力', '基于 isFeatureSupported 特性位')
        Column() {
          Flex({ wrap: FlexWrap.Wrap }) {
            ForEach(this.wifi.features, (feature: string) => {
              Text(feature)
                .fontSize(11)
                .fontColor('#0A59F7')
                .backgroundColor('#EFF6FF')
                .padding({ left: 8, right: 8, top: 5, bottom: 5 })
                .borderRadius(6)
                .margin({ right: 6, bottom: 6 })
            }, (feature: string) => feature)
          }
          .width('100%')
          if (this.wifi.features.length === 0) {
            Text('未读取到特性信息').fontSize(12).fontColor('#94A3B8')
          }
        }
        .width('100%')
        .padding({ left: 14, right: 14, bottom: 12 })
        .backgroundColor('#FFFFFF')
        .borderRadius(12)
        .margin({ bottom: 12 })

        this.card('IP 信息', '当前 WLAN 网络')
        Column() {
          this.infoRow('IP 地址', this.wifi.ip)
          this.infoRow('网关', this.wifi.gateway)
          this.infoRow('子网掩码', this.wifi.netmask)
          this.infoRow('主 DNS', this.wifi.dns)
        }
        .width('100%')
        .padding({ left: 14, right: 14, bottom: 10 })
        .backgroundColor('#FFFFFF')
        .borderRadius(12)
        .margin({ bottom: 12 })

        this.card('Wi-Fi 信道强度图', '按频段 · 同信道取最强 · 绿强 / 黄中 / 红弱')
        Column() {
          if (this.buildBars().length === 0) {
            Text('暂无信道数据，请开启 Wi-Fi 与定位后重新扫描')
              .fontSize(12)
              .fontColor('#94A3B8')
              .padding({ bottom: 8 })
          } else {
            ForEach(['2.4 GHz', '5 GHz', '6 GHz'], (band: string) => {
              if (this.barsFor(band).length > 0) {
                Text(band)
                  .fontSize(12)
                  .fontWeight(FontWeight.Bold)
                  .fontColor('#0A59F7')
                  .margin({ top: 6, bottom: 4 })
                Scroll() {
                  Row() {
                    ForEach(this.barsFor(band), (bar: ChannelBarItem) => {
                      this.channelBar(bar)
                    }, (bar: ChannelBarItem) => bar.band + bar.channel.toString())
                  }
                  .width((this.barsFor(band).length * 28).toString() + 'vp')
                  .alignItems(VerticalAlign.Bottom)
                }
                .width('100%')
                .scrollable(ScrollDirection.Horizontal)
                .scrollBar(BarState.Off)
              }
            }, (band: string) => band)
          }
          Divider().color('#E2E8F0').height(1).margin({ top: 8, bottom: 4 })
          this.signalLegend()
        }
        .width('100%')
        .padding({ left: 14, right: 14, bottom: 12 })
        .backgroundColor('#FFFFFF')
        .borderRadius(12)
        .margin({ bottom: 12 })

        this.card('附近热点', '按信号强度排序，最多 8 个 · 红黄绿三色分级')
        Column() {
          ForEach(this.wifi.apList, (ap: ApItem) => {
            Column() {
              Row() {
                Text(ap.ssid).fontSize(13).fontColor('#182230').layoutWeight(1).maxLines(1)
                Text(ap.rssi.toString() + ' dBm')
                  .fontSize(11)
                  .fontColor(gradeColor(gradeWifiRssi(ap.rssi)))
                  .fontWeight(FontWeight.Medium)
              }
              .width('100%')
              Row() {
                Text(ap.band + ' · ' + ap.frequency.toString() + ' MHz')
                  .fontSize(11).fontColor('#64748B')
                Blank()
                Text(ap.security).fontSize(11).fontColor('#0A59F7')
              }
              .width('100%')
              .margin({ top: 3 })
            }
            .width('100%')
            .padding({ top: 7, bottom: 7 })
          }, (ap: ApItem) => ap.ssid + ap.frequency.toString())
          if (this.wifi.apList.length === 0) {
            Text('暂无扫描结果').fontSize(12).fontColor('#94A3B8')
          }
        }
        .width('100%')
        .padding({ left: 14, right: 14, bottom: 10 })
        .backgroundColor('#FFFFFF')
        .borderRadius(12)
        .margin({ bottom: 12 })
      }
      .width('100%')
      .padding({ left: 14, right: 14, top: 14, bottom: 24 })
    }
    .width('100%')
    .height('100%')
    .scrollBar(BarState.Auto)
  }

  @Builder
  protocolCard(info: ProtocolInfo) {
    Column() {
      Row() {
        Column() {
          Text(info.title)
            .fontSize(16)
            .fontWeight(FontWeight.Bold)
            .fontColor('#182230')
          Text(info.badge)
            .fontSize(10)
            .fontColor(info.color)
            .margin({ top: 2 })
        }
        .alignItems(HorizontalAlign.Start)
        .layoutWeight(1)
      }
      .width('100%')
      .margin({ bottom: 8 })

      Text(info.summary)
        .fontSize(12)
        .fontColor('#475569')
        .lineHeight(18)
        .width('100%')

      Divider().color('#E2E8F0').height(1).margin({ top: 10, bottom: 6 })

      ForEach(info.points, (point: string) => {
        Row() {
          Circle({ width: 5, height: 5 }).fill(info.color).margin({ right: 8, top: 5 })
          Text(point).fontSize(12).fontColor('#334155').layoutWeight(1).lineHeight(18)
        }
        .width('100%')
        .padding({ top: 4, bottom: 4 })
        .alignItems(VerticalAlign.Top)
      }, (point: string) => point)
    }
    .width('100%')
    .padding(14)
    .backgroundColor('#FFFFFF')
    .borderRadius(12)
    .margin({ bottom: 12 })
  }

  @Builder
  protocolsView() {
    Scroll() {
      Column() {
        this.card('当前网络画像', '实时识别')
        Column() {
          this.infoRow('数据制式', this.cell.rat)
          this.infoRow('NSA / SA', this.cell.nsaState)
          this.infoRow('运营商', this.cell.operator)
          this.infoRow('Wi-Fi 协议', this.wifi.standard)
        }
        .width('100%')
        .padding({ left: 14, right: 14, bottom: 10 })
        .backgroundColor('#FFFFFF')
        .borderRadius(12)
        .margin({ bottom: 12 })

        ForEach(this.protocols, (info: ProtocolInfo) => {
          this.protocolCard(info)
        }, (info: ProtocolInfo) => info.title)
      }
      .width('100%')
      .padding({ left: 14, right: 14, top: 14, bottom: 24 })
    }
    .width('100%')
    .height('100%')
    .scrollBar(BarState.Auto)
  }

  @Builder
  chipButton(label: string, selected: boolean, onTap: () => void) {
    Button(label)
      .fontSize(12)
      .height(30)
      .padding({ left: 10, right: 10 })
      .backgroundColor(selected ? '#EFF6FF' : '#F1F5F9')
      .fontColor(selected ? '#2563EB' : '#64748B')
      .border(selected ? { width: 1, color: '#2563EB' } : { width: 0, color: '#F1F5F9' })
      .borderRadius(8)
      .onClick(onTap)
  }

  @Builder
  trendBars(points: TrendPoint[]) {
    Column() {
      Row() {
        Text('近 30 秒趋势')
          .fontSize(13)
          .fontWeight(FontWeight.Medium)
          .fontColor('#182230')
        Blank()
        Text('下行').fontSize(10).fontColor('#2563EB').margin({ right: 10 })
        Text('上行').fontSize(10).fontColor('#0D9488')
      }
      .width('100%')
      .margin({ bottom: 8 })

      Row() {
        ForEach(points, (point: TrendPoint, index: number) => {
          Column() {
            Column()
              .width(5)
              .height((Math.max(point.downMbps / this.trendPeak(), 0.02) * 70).toString() + 'vp')
              .backgroundColor('#2563EB')
              .borderRadius({ topLeft: 2, topRight: 2 })
            Column()
              .width(5)
              .height((Math.max(point.upMbps / this.trendPeak(), 0.02) * 70).toString() + 'vp')
              .backgroundColor('#0D9488')
              .borderRadius({ topLeft: 2, topRight: 2 })
              .margin({ top: 2 })
          }
          .margin({ right: 3 })
          .justifyContent(FlexAlign.End)
        }, (point: TrendPoint, index: number) => index.toString())
      }
      .width('100%')
      .height(78)
      .alignItems(VerticalAlign.Bottom)
      .justifyContent(FlexAlign.End)

      Row() {
        Text('-30s').fontSize(10).fontColor('#94A3B8')
        Blank()
        Text('峰值 ' + this.trendPeak().toFixed(1) + ' Mbps').fontSize(10).fontColor('#94A3B8')
        Blank()
        Text('现在').fontSize(10).fontColor('#94A3B8')
      }
      .width('100%')
      .margin({ top: 4 })
    }
    .width('100%')
  }

  private trendPeak(): number {
    let peak: number = 10;
    for (const point of this.trend) {
      if (point.downMbps > peak) {
        peak = point.downMbps;
      }
      if (point.upMbps > peak) {
        peak = point.upMbps;
      }
    }
    return peak * 1.15;
  }

  @Builder
  speedView() {
    Scroll() {
      Column() {
        this.card('网络测速', '')
        Column() {
          Row() {
            Text(this.link.transport)
              .fontSize(11)
              .fontColor('#2563EB')
              .backgroundColor('#EFF6FF')
              .padding({ left: 8, right: 8, top: 3, bottom: 3 })
              .borderRadius(6)
            Blank()
            this.gradeBadge(this.phaseText(), this.phaseTone())
          }
          .width('100%')

          Row() {
            Column() {
              Text(this.liveDown().toFixed(1))
                .fontSize(28)
                .fontWeight(FontWeight.Bold)
                .fontColor('#2563EB')
              Text('下行 Mbps').fontSize(11).fontColor('#94A3B8')
            }
            .layoutWeight(1)
            .alignItems(HorizontalAlign.Center)
            Column() {
              Text(this.liveUp().toFixed(1))
                .fontSize(28)
                .fontWeight(FontWeight.Bold)
                .fontColor('#0D9488')
              Text('上行 Mbps').fontSize(11).fontColor('#94A3B8')
            }
            .layoutWeight(1)
            .alignItems(HorizontalAlign.Center)
          }
          .width('100%')
          .margin({ top: 10, bottom: 6 })

          this.infoRow('本次流量', ((this.speedResult.downBytes + this.speedResult.upBytes) / 1000000).toFixed(1) + ' MB')
          this.infoRow('已用时长', this.speedResult.elapsedSec.toFixed(1) + ' s')
          this.infoRow('测速上限', this.limitText())
          if (this.speedResult.error.length > 0) {
            Text(this.speedResult.error).fontSize(11).fontColor('#EF4444').margin({ top: 4 })
          }
          Button(this.running() ? '停止测速' : '开始测速')
            .width('100%')
            .height(40)
            .fontSize(14)
            .fontWeight(FontWeight.Medium)
            .backgroundColor(this.running() ? '#EF4444' : '#2563EB')
            .borderRadius(10)
            .margin({ top: 8 })
            .onClick(() => {
              if (this.running()) {
                this.stopSpeedTest();
              } else {
                this.startSpeedTest();
              }
            })
        }
        .width('100%')
        .padding({ left: 14, right: 14, bottom: 12 })
        .backgroundColor('#FFFFFF')
        .borderRadius(12)
        .margin({ bottom: 12 })

        this.card('速率趋势', '')
        Column() {
          this.trendBars(this.trend)
        }
        .width('100%')
        .padding({ left: 14, right: 14, bottom: 12 })
        .backgroundColor('#FFFFFF')
        .borderRadius(12)
        .margin({ bottom: 12 })

        this.card('网络环境', '')
        Column() {
          this.infoRow('连接方式', this.link.transport)
          this.infoRow('链路标注', this.link.detail)
          this.infoRow('IPv4', this.link.ipv4)
          this.infoRow('IPv6', this.link.ipv6)
          if (this.link.transport === 'Wi-Fi') {
            this.infoRow('Wi-Fi 名称', this.wifi.ssid)
            this.infoRow('协商速率',
              this.wifi.rxLinkSpeed > 0 ? this.wifi.rxLinkSpeed.toString() + ' Mbps' :
                (this.wifi.linkSpeed > 0 ? this.wifi.linkSpeed.toString() + ' Mbps' : '—'))
            this.infoRow('协议 / 信道',
              this.wifi.standard + (this.wifi.channel > 0 ? ' · CH ' + this.wifi.channel.toString() : ''))
            Row() {
              Text('信号强度').fontSize(13).fontColor('#64748B').width('38%')
              Text(this.wifi.rssi !== 0 ? this.wifi.rssi.toString() + ' dBm' : '—')
                .fontSize(13)
                .fontColor(gradeColor(gradeWifiRssi(this.wifi.rssi)))
                .fontWeight(FontWeight.Medium)
                .layoutWeight(1)
                .textAlign(TextAlign.End)
              this.gradeBadge(gradeLabel(gradeWifiRssi(this.wifi.rssi)), gradeWifiRssi(this.wifi.rssi))
            }
            .width('100%')
            .padding({ top: 6, bottom: 6 })
          }
          if (this.link.transport === '蜂窝移动数据') {
            this.infoRow('运营商',
              this.profile.show5A ? this.profile.fiveALabel(this.cell.operator) : this.cell.operator)
            if (this.profile.show5A) {
              Text(FIVE_A_NOTE)
                .fontSize(10)
                .fontColor('#94A3B8')
                .margin({ top: 2 })
              Text(API_NOTICE)
                .fontSize(10)
                .fontColor('#94A3B8')
                .lineHeight(15)
                .margin({ top: 4 })
            } else if (this.profile.apiRestricted) {
              Text(API_NOTICE)
                .fontSize(10)
                .fontColor('#94A3B8')
                .lineHeight(15)
                .margin({ top: 4 })
            } else {
              this.infoRow('网络制式', this.cell.rat)
              this.infoRow('网络频段', '公开 API 未开放')
              this.infoRow('NSA / SA', this.cell.nsaState)
            }
          }
        }
        .width('100%')
        .padding({ left: 14, right: 14, bottom: 10 })
        .backgroundColor('#FFFFFF')
        .borderRadius(12)
        .margin({ bottom: 12 })

        this.card('测速设置', '')
        Column() {
          Row() {
            this.chipButton('参数', this.configTab === 0, () => { this.configTab = 0; })
            this.chipButton('CONF', this.configTab === 1, () => { this.configTab = 1; })
          }
          .width('100%')
          .margin({ bottom: 10 })

          if (this.configTab === 0) {
            Text('测速时长').fontSize(12).fontColor('#64748B').margin({ bottom: 5 })
            Flex({ wrap: FlexWrap.Wrap }) {
              this.chipButton('不限', this.speedConfig.durationSec === 0, () => {
                this.applyConfig(this.withDuration(0));
              })
              this.chipButton('10s', this.speedConfig.durationSec === 10, () => {
                this.applyConfig(this.withDuration(10));
              })
              this.chipButton('30s', this.speedConfig.durationSec === 30, () => {
                this.applyConfig(this.withDuration(30));
              })
              this.chipButton('60s', this.speedConfig.durationSec === 60, () => {
                this.applyConfig(this.withDuration(60));
              })
              this.chipButton('自定义', ![0, 10, 30, 60].includes(this.speedConfig.durationSec), () => {
                const sec: number = Number(this.customSeconds);
                this.applyConfig(this.withDuration(isFinite(sec) && sec > 0 ? Math.floor(sec) : 15));
              })
            }
            if (![0, 10, 30, 60].includes(this.speedConfig.durationSec)) {
              TextInput({ placeholder: '自定义秒数', text: this.customSeconds })
                .height(36)
                .backgroundColor('#F8FAFC')
                .margin({ top: 6 })
                .onChange((value: string) => { this.customSeconds = value; })
            }

            Text('流量上限').fontSize(12).fontColor('#64748B').margin({ top: 10, bottom: 5 })
            Flex({ wrap: FlexWrap.Wrap }) {
              this.chipButton('不限', this.speedConfig.limitMb === 0, () => {
                this.applyConfig(this.withLimit(0));
              })
              this.chipButton('50MB', this.speedConfig.limitMb === 50, () => {
                this.applyConfig(this.withLimit(50));
              })
              this.chipButton('100MB', this.speedConfig.limitMb === 100, () => {
                this.applyConfig(this.withLimit(100));
              })
              this.chipButton('500MB', this.speedConfig.limitMb === 500, () => {
                this.applyConfig(this.withLimit(500));
              })
              this.chipButton('自定义', ![0, 50, 100, 500].includes(this.speedConfig.limitMb), () => {
                const mb: number = Number(this.customMb);
                this.applyConfig(this.withLimit(isFinite(mb) && mb > 0 ? Math.floor(mb) : 200));
              })
            }
            if (![0, 50, 100, 500].includes(this.speedConfig.limitMb)) {
              TextInput({ placeholder: '自定义 MB', text: this.customMb })
                .height(36)
                .backgroundColor('#F8FAFC')
                .margin({ top: 6 })
                .onChange((value: string) => { this.customMb = value; })
            }

            Text('测速方向 / 并发').fontSize(12).fontColor('#64748B').margin({ top: 10, bottom: 5 })
            Flex({ wrap: FlexWrap.Wrap }) {
              this.chipButton('双向', this.speedConfig.mode === 'both', () => {
                this.applyConfig(this.withMode('both'));
              })
              this.chipButton('下载', this.speedConfig.mode === 'download', () => {
                this.applyConfig(this.withMode('download'));
              })
              this.chipButton('上传', this.speedConfig.mode === 'upload', () => {
                this.applyConfig(this.withMode('upload'));
              })
              this.chipButton('1 连接', this.speedConfig.connections === 1, () => {
                this.applyConfig(this.withConnections(1));
              })
              this.chipButton('2 连接', this.speedConfig.connections === 2, () => {
                this.applyConfig(this.withConnections(2));
              })
            }

            Text('自定义测速地址').fontSize(12).fontColor('#2563EB')
              .margin({ top: 10 })
              .onClick(() => { this.showServer = !this.showServer; })
            if (this.showServer) {
              TextInput({ placeholder: '下载地址', text: this.speedConfig.downloadUrl })
                .height(36)
                .backgroundColor('#F8FAFC')
                .margin({ top: 6 })
                .onChange((value: string) => {
                  this.speedConfig.downloadUrl = value;
                })
              TextInput({ placeholder: '上传地址', text: this.speedConfig.uploadUrl })
                .height(36)
                .backgroundColor('#F8FAFC')
                .margin({ top: 6 })
                .onChange((value: string) => {
                  this.speedConfig.uploadUrl = value;
                })
            }
          } else {
            TextArea({ text: this.confText, placeholder: '粘贴 CONF 内容' })
              .width('100%')
              .height(170)
              .fontSize(12)
              .fontFamily('monospace')
              .backgroundColor('#F8FAFC')
              .borderRadius(8)
              .onChange((value: string) => { this.confText = value; })
            if (this.confError.length > 0) {
              Text(this.confError).fontSize(11).fontColor('#EF4444').margin({ top: 6 })
            }
            Row() {
              Button('导入 .conf')
                .fontSize(12)
                .height(36)
                .layoutWeight(1)
                .backgroundColor('#F1F5F9')
                .fontColor('#182230')
                .onClick(() => { void this.importConfFile(); })
              Button('应用 CONF')
                .fontSize(12)
                .height(36)
                .layoutWeight(1)
                .backgroundColor('#2563EB')
                .margin({ left: 8 })
                .onClick(() => { this.applyConfText(this.confText); })
            }
            .width('100%')
            .margin({ top: 8 })
            Text('恢复默认配置')
              .fontSize(12)
              .fontColor('#2563EB')
              .margin({ top: 10 })
              .onClick(() => { this.applyConfig(new SpeedConfig()); })
          }
        }
        .width('100%')
        .padding({ left: 14, right: 14, bottom: 12 })
        .backgroundColor('#FFFFFF')
        .borderRadius(12)
        .margin({ bottom: 12 })
      }
      .width('100%')
      .padding({ left: 14, right: 14, top: 14, bottom: 24 })
    }
    .width('100%')
    .height('100%')
    .scrollBar(BarState.Auto)
  }

  private running(): boolean {
    return this.speedResult.phase === 'download' || this.speedResult.phase === 'upload';
  }

  private liveDown(): number {
    return this.running() ? this.speedResult.downMbps : (this.trend.length > 0 ? this.trend[this.trend.length - 1].downMbps : 0);
  }

  private liveUp(): number {
    return this.running() ? this.speedResult.upMbps : (this.trend.length > 0 ? this.trend[this.trend.length - 1].upMbps : 0);
  }

  private phaseText(): string {
    if (this.speedResult.phase === 'download') {
      return '下载测速中';
    }
    if (this.speedResult.phase === 'upload') {
      return '上传测速中';
    }
    if (this.speedResult.phase === 'finished') {
      return '已完成';
    }
    if (this.speedResult.phase === 'stopped') {
      return '已停止';
    }
    if (this.speedResult.phase === 'error') {
      return '失败';
    }
    return this.speedConfig.unlimited ? '无限制流量' : '已设置上限';
  }

  private phaseTone(): string {
    if (this.speedResult.phase === 'error') {
      return 'weak';
    }
    if (this.running()) {
      return 'strong';
    }
    return 'medium';
  }

  private limitText(): string {
    let text: string = '';
    if (this.speedConfig.durationSec > 0) {
      text += this.speedConfig.durationSec.toString() + ' 秒';
    }
    if (this.speedConfig.limitMb > 0) {
      if (text.length > 0) {
        text += ' · ';
      }
      text += this.speedConfig.limitMb.toString() + ' MB';
    }
    return text.length > 0 ? text : '无限制';
  }

  private withDuration(seconds: number): SpeedConfig {
    const next: SpeedConfig = new SpeedConfig();
    next.durationSec = seconds;
    next.limitMb = this.speedConfig.limitMb;
    next.mode = this.speedConfig.mode;
    next.connections = this.speedConfig.connections;
    next.downloadUrl = this.speedConfig.downloadUrl;
    next.uploadUrl = this.speedConfig.uploadUrl;
    return next;
  }

  private withLimit(mb: number): SpeedConfig {
    const next: SpeedConfig = new SpeedConfig();
    next.durationSec = this.speedConfig.durationSec;
    next.limitMb = mb;
    next.mode = this.speedConfig.mode;
    next.connections = this.speedConfig.connections;
    next.downloadUrl = this.speedConfig.downloadUrl;
    next.uploadUrl = this.speedConfig.uploadUrl;
    return next;
  }

  private withMode(mode: string): SpeedConfig {
    const next: SpeedConfig = new SpeedConfig();
    next.durationSec = this.speedConfig.durationSec;
    next.limitMb = this.speedConfig.limitMb;
    next.mode = mode;
    next.connections = this.speedConfig.connections;
    next.downloadUrl = this.speedConfig.downloadUrl;
    next.uploadUrl = this.speedConfig.uploadUrl;
    return next;
  }

  private withConnections(count: number): SpeedConfig {
    const next: SpeedConfig = new SpeedConfig();
    next.durationSec = this.speedConfig.durationSec;
    next.limitMb = this.speedConfig.limitMb;
    next.mode = this.speedConfig.mode;
    next.connections = count;
    next.downloadUrl = this.speedConfig.downloadUrl;
    next.uploadUrl = this.speedConfig.uploadUrl;
    return next;
  }

  build() {
    Column() {
      Row() {
        Column() {
          Text('NetScope')
            .fontSize(22)
            .fontWeight(FontWeight.Bold)
            .fontColor('#182230')
        }
        .alignItems(HorizontalAlign.Start)
        .layoutWeight(1)

        Column() {
          Text('刷新').fontSize(12).fontColor('#0A59F7')
        }
        .onClick(() => {
          this.refresh();
        })
        .padding({ left: 12, right: 12, top: 6, bottom: 6 })
        .borderRadius(8)
        .backgroundColor('#EFF6FF')
      }
      .width('100%')
      .padding({ left: 16, right: 16, top: 14, bottom: 8 })

      Tabs({ barPosition: BarPosition.Start, index: this.currentTab }) {
        TabContent() {
          this.cellularView()
        }
        .tabBar('蜂窝网络')

        TabContent() {
          this.wifiView()
        }
        .tabBar('WiFi 协议')

        TabContent() {
          this.speedView()
        }
        .tabBar('测速')

        TabContent() {
          this.protocolsView()
        }
        .tabBar('通信协议')
      }
      .width('100%')
      .layoutWeight(1)
      .barHeight(46)
      .onChange((index: number) => {
        this.currentTab = index;
      })
    }
    .width('100%')
    .height('100%')
    .backgroundColor('#F5F7FA')
  }
}
