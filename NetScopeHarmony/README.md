# NetScope（纯血鸿蒙版）

基于 HarmonyOS NEXT / ArkTS 的网络频谱仪，工程为 DevEco Studio Stage 模型，未使用任何 Android 兼容层代码。

## 功能

- **蜂窝网络**：读取默认数据卡槽的 PS/CS 制式、运营商、PLMN、注册状态、NSA/SA 状态、载波聚合、5G 能力、各制式信号格数与 dBm（绿强 / 黄中 / 红弱三色分级），以及每秒刷新的蜂窝实时上下行速率。RSRP / RSRQ / SINR 提供手动输入即时三色评估。
- **5G 频段推算**：输入 NR-ARFCN，按 3GPP TS 38.101 全球频率栅格换算下行频率并反推 NR 频段号（n1/n3/n28/n41/n78/n79 等）。
- **WiFi 协议**：读取当前协商的 Wi-Fi 标准、AP 最高级别（Wi-Fi 6/6+/7）、频段/频率/信道号/信道带宽、协商速率、RSSI、IP/DNS，以及 Wi-Fi 特性位、附近热点和 **Wi-Fi 信道强度图**（按频段分组、绿黄红三色强弱）。实时显示 WLAN 网卡速率。
- **通信协议**：识别当前 5G SA / NSA / 4G LTE / 3G，并给出 5G NR、4G LTE、3G WCDMA·TD-SCDMA·CDMA2000 的要点和代际演进关系。

## 目录

```text
NetScopeHarmony/
├── AppScope/                       应用级配置与资源
├── entry/src/main/
│   ├── module.json5                权限与 Ability 配置
│   ├── ets/entryability/           Ability 入口
│   ├── ets/model/                  数据模型
│   ├── ets/data/                   网络采集、频段表、三色分级与信道图
│   ├── ets/pages/Index.ets         三个功能页
│   └── resources/                  字符串、颜色、图标、页面路由
├── build-profile.json5             工程构建配置
└── oh-package.json5                依赖配置
```

## 构建

使用 DevEco Studio 打开本目录，连接真机后运行 `entry` 模块。

命令行构建（需已安装 DevEco 工具链并配置 `DEVECO_SDK_HOME`）：

```bash
ohpm install
hvigorw --mode module -p module=entry@default assembleHap --no-daemon
```

产物路径：`entry/build/default/outputs/default/entry-default-unsigned.hap`

根目录已复制一份：`NetScope-v1.1.0-harmony-unsigned.hap`（约 199 KB，SHA-256 `5cf954aa1299910f2dda2ad60f12b90843053f697bd8b090d355ec907952f7aa`）。

unsigned HAP 可通过 `hdc install` 安装到模拟器；真机分发需要签名。已在 DevEco Studio 中通过 **File → Project Structure → Signing Configs → Automatically generate signature** 完成调试签名，工程根目录提供已签名包：`NetScope-v1.1.0-harmony-signed.hap`（239 KB，SHA-256 `e041adbcaa1e210df67f61285044ea7b594bb2a14936a9392e58458b8d295ed5`）。该调试签名绑定了本机 Mate70（UDID `52S0225530007641`），可直接在真机安装；换设备需要重新自动签名。

已通过 `hdc install` 与 DevEco Run 安装到 Mate70 并成功启动，包名 `com.example.netscope.harmony`。

## 权限

在 `entry/src/main/module.json5` 中声明：

- `ohos.permission.GET_NETWORK_INFO`：读取蜂窝网络制式、注册状态、信号。
- `ohos.permission.GET_WIFI_INFO`：读取 Wi-Fi 连接信息、特性位与扫描结果。

两者均为 system_grant 级别，安装时授予，无需运行时弹窗。

## 三色信号分级与 Wi‑Fi 信道强度图

统一采用 **绿 = 强 / 黄 = 中 / 红 = 弱** 三色标注，阈值如下：

| 指标 | 强（绿） | 中（黄） | 弱（红） |
| --- | --- | --- | --- |
| RSRP | ≥ -90 dBm | -90 ~ -105 dBm | < -105 dBm |
| RSRQ | ≥ -10 dB | -10 ~ -17 dB | < -17 dB |
| SINR | ≥ 13 dB | 0 ~ 13 dB | < 0 dB |
| RSSI（蜂窝） | ≥ -65 dBm | -65 ~ -85 dBm | < -85 dBm |
| RSSI（Wi‑Fi） | ≥ -60 dBm | -60 ~ -70 dBm | < -70 dBm |

- 蜂窝页：各制式 dBm 显示数值 + 三色等级标记；RSRP / RSRQ / SINR 因公开 API 不提供原始值，提供手动输入即时分级。
- Wi‑Fi 页：新增「Wi‑Fi 信道强度图」，按 2.4 / 5 / 6 GHz 分组，同一信道取扫描到的最强 AP，柱子高度映射 RSSI，颜色表示强弱，描边柱为当前连接信道；附近热点 RSSI 同步三色。
- 分级逻辑集中在 `ets/data/SignalGrade.ets`，阈值为行业常用口径，仅供参考。

## 能力边界

1. 鸿蒙公开 API **不提供当前 NR-ARFCN、Cell ID 或小区频段**。因此“5G 频段”采用手动输入 ARFCN 后本地推算的方式，而不是伪装成直接读取。
2. 系统未提供“手机支持 Wi-Fi 6/7”的独立能力列表。应用展示的是当前连接协商协议、AP 最高级别以及 `isFeatureSupported` 特性位；能连上 Wi-Fi 6/7 热点本身即说明终端支持对应协议。
3. NSA 模式下，部分机型和网络不会上报 NR 信号格数与 dBm；此时以 `nsaState = EN-DC 双连接` 作为 5G NSA 的判据。
4. `getScanInfoList()` 返回的是系统缓存的热点列表，不是主动发起扫描的结果。

## 已核对的公开 API

- `@kit.TelephonyKit` → `radio.getRadioTech`、`radio.getNetworkState`、`radio.getSignalInformationSync`、`radio.isNRSupported`、`data.getDefaultCellularDataSlotIdSync`
- `@kit.ConnectivityKit` → `wifiManager.getLinkedInfo`、`getIpInfo`、`getScanInfoList`、`isFeatureSupported`、`isWifiActive`
- `@kit.NetworkKit` → `statistics.getCellularRxBytes/TxBytes`、`getIfaceRxBytes/TxBytes('wlan0')`
