# NetScope — 网络频谱仪

> 查看 5G / 4G / 3G 频段、实时连接速率与 Wi‑Fi 协议能力的原生工具，提供 **Android**、**HarmonyOS NEXT（纯血鸿蒙）** 与 **iOS** 三个独立版本。

![Kotlin](https://img.shields.io/badge/Kotlin-2.0.21-7F52FF?logo=kotlin\&logoColor=white)

![ArkTS](https://img.shields.io/badge/ArkTS-HarmonyOS%20NEXT-0A59F7)

![Swift](https://img.shields.io/badge/Swift-5.9%20SwiftUI-F05138?logo=swift\&logoColor=white)

![Android](https://img.shields.io/badge/Android-API%2026%2B-3DDC84?logo=android\&logoColor=white)

![HarmonyOS](https://img.shields.io/badge/HarmonyOS-26.0.0-0A59F7)

![iOS](https://img.shields.io/badge/iOS-16.0%2B-000000?logo=apple\&logoColor=white)

本仓库包含三个**相互独立**的工程，代码不共享、不依赖任何兼容层：

| 目录                                     | 平台             | 技术栈                                        | 包名                             |
| -------------------------------------- | -------------- | ------------------------------------------ | ------------------------------ |
| [`NetScope/`](NetScope/)               | Android 8.0+   | Kotlin 2.0.21 + Jetpack Compose Material 3 | `com.example.netscope`         |
| [`NetScopeHarmony/`](NetScopeHarmony/) | HarmonyOS NEXT | ArkTS + DevEco Stage 模型                    | `com.example.netscope.harmony` |
| [`NetScopeiOS/`](NetScopeiOS/)         | iOS 16.0+      | Swift 5 + SwiftUI                          | `com.example.netscope.ios`     |

网络状态读取仅使用系统公开接口；**测速功能会向 CONF 中配置的测速服务器发送真实 HTTP 流量**，默认使用 Cloudflare 公开测速端点，可在 CONF / 设置中更换。

---

## 功能对比

| 功能                   | Android 版                                       | HarmonyOS NEXT 版                            | iOS 版                              |
| -------------------- | ----------------------------------------------- | ------------------------------------------- | ---------------------------------- |
| 蜂窝制式、运营商、PLMN、注册状态   | 支持                                              | 支持                                          | 制式 / 运营商 / MCC / MNC             |
| 5G SA / NSA（EN‑DC）识别 | `TelephonyDisplayInfo` 判定                       | `nsaState` + 无线制式判定                         | `NR` / `NRNSA` 常量判定             |
| NR‑ARFCN 与频段         | 自动读取 `getNrarfcn()`，按 3GPP TS 38.101 反推频段       | 手动输入 ARFCN，本地按同一栅格推算                        | 手动输入 ARFCN，本地按同一栅格推算          |
| 信号质量（绿强/黄中/红弱三色） | RSRP / RSRQ / SINR / RSSI 自动读取并分级             | dBm 自动分级；RSRP/RSRQ/SINR 手动输入分级              | 手动输入 RSRP/RSRQ/SINR 分级          |
| 实时上下行速率              | `TrafficStats`，1 秒窗口                            | `@kit.NetworkKit` statistics，1 秒窗口          | ❌ 系统不开放                         |
| Wi‑Fi 协议能力           | `isWifiStandardSupported()` 检测 Wi‑Fi 4/5/6/6E/7 | 当前协商标准 + AP 最高类别 + `isFeatureSupported` 特性位 | ❌ 系统不开放                         |
| Wi‑Fi 链路信息           | 频段、信道、协商速率、安全协议、IP/DNS、附近热点 + 信道强度图              | 频段、频率、信道号、协商速率、RSSI、IP/DNS、附近热点 + 信道强度图      | SSID / BSSID / IP / 掩码 + 手动信道强度图 |
| 5G → 3G 协议科普         | 5G NR / 4G LTE / 3G WCDMA·TD‑SCDMA·CDMA2000     | 同左，含代际演进关系                                  | 同左，含三平台能力对比                       |
| CONF 配置测速            | 导入 `.conf` / 粘贴文本 / 参数设置                  | 导入 `.conf` / 粘贴文本 / 参数设置                      | 导入 `.conf` / 粘贴文本 / 参数设置           |
| 实时速率 + 30 秒趋势       | 真实 HTTP 流测速，1 秒窗口采样                     | `requestInStream` 流式下载 + 分块上传                  | `URLSession` 流式下载 + 分块上传             |
| 测速环境标注              | IPv4/IPv6、Wi-Fi 名称与协商速率、USB 2.0 480 Mbps、运营商/制式/频段 | IPv4/IPv6、Wi-Fi 名称与协商速率、以太网/USB 标注、运营商/制式 | IPv4/IPv6、Wi-Fi 名称、蜂窝运营商/制式、以太网/USB 标注 |

四个页面：**蜂窝网络**、**Wi‑Fi 协议**、**测速**、**通信协议**。iOS 版受系统沙盒限制，不可用的字段在界面中明确标注，不使用私有 API。

### 华为 Mate 60 系列及以后机型的 5A 标注

华为 Mate 60 系列及以后的新机系统不再向第三方应用开放 NR-ARFCN、RSRP / RSRQ / SINR、小区频段等底层 API 接口。当检测到这类机型运行在**纯血鸿蒙（HarmonyOS NEXT / 5+）**上——无论是通过**卓易通转译运行的 Android 版**，还是**纯血鸿蒙原生版**——界面会直接标注「**运营商 5A**」（如「中国联通 5A」），并在下方说明：**5A 是 5G 和 4G 智能优选网络**，同时给出系统 API 限制提示。非该范围的机型仍按实际检测到的制式与测量值显示。

### 三色信号分级与 Wi‑Fi 信道强度图

三端统一采用 **绿 = 强 / 黄 = 中 / 红 = 弱** 标注信号测量值：

| 指标 | 强（绿） | 中（黄） | 弱（红） |
| --- | --- | --- | --- |
| RSRP | ≥ -90 dBm | -90 ~ -105 dBm | < -105 dBm |
| RSRQ | ≥ -10 dB | -10 ~ -17 dB | < -17 dB |
| SINR | ≥ 13 dB | 0 ~ 13 dB | < 0 dB |
| RSSI（蜂窝） | ≥ -65 dBm | -65 ~ -85 dBm | < -85 dBm |
| RSSI（Wi‑Fi） | ≥ -60 dBm | -60 ~ -70 dBm | < -70 dBm |

- **Android**：蜂窝页与每个小区卡片的 RSRP / RSRQ / SINR / RSSI 全部三色显示；Wi‑Fi 页新增按 2.4 / 5 / 6 GHz 分组的信道强度图，同信道取最强 AP，描边柱为当前连接信道。
- **HarmonyOS NEXT**：可读取的 dBm 自动三色分级；RSRP / RSRQ / SINR 因公开 API 不提供原始值，改为手动输入即时分级；Wi‑Fi 页同样提供信道强度图。
- **iOS**：系统不提供原始信号值与热点扫描，蜂窝页与 Wi‑Fi 页分别提供手动输入的三色分级与信道强度图。

阈值为行业常用口径，不同厂商实现略有差异，仅供参考。

### CONF 测速配置

测速页支持 **导入 `.conf` 文件**、**粘贴 CONF 文本** 或直接在「参数」中设置时长 / 流量上限 / 方向 / 并发 / 服务器地址。`seconds=0`、`limit_mb=0` 表示无限制流量，测速会持续进行直到手动停止；也可设置任一上限，先到先停。

```conf
# NetScope 测速配置
seconds=0
limit_mb=0
mode=both
connections=1
download_url=https://speed.cloudflare.com/__down?bytes=100000000
upload_url=https://speed.cloudflare.com/__up
```

兼容键名：`duration` / `time`、`data_limit_mb` / `max_mb`、`unlimited=true`、`server`、`threads`。测速同时显示实时上下行、近 30 秒趋势、IPv4 / IPv6 地址，以及连接路径标注：Wi‑Fi 显示名称与协商速率；蜂窝显示运营商、网络制式与频段（Android）；有线 / USB 网络共享标注总线规格（如 USB 2.0 · 480 Mbps）。

### 测速资源 CONF 配置包

[`NetScope-confs/`](NetScope-confs/) 提供开箱即用的主流网站测速配置，打包下载见 `NetScope-confs-v1.0.0.zip`：

- **阿里**：阿里云镜像站 Ubuntu 索引包、钉钉 Windows 安装包 8.2.0
- **百度**：百度网盘 Windows 安装包 8.10.3.102
- **腾讯**：微信 Windows 安装包、腾讯云镜像站 Ubuntu 索引包
- **米哈游**：原神官方安装器、崩坏：星穹铁道 4.4.0 游戏包、绝区零 3.3.0 预下载游戏包
- **字节跳动**：抖音 Windows 客户端 8.8.1 x64
- **网易**：网易云音乐 Windows 安装包
- **通用**：Cloudflare 100 MB 下行基线与公开上行端点

每个站点配置默认 `mode=download`、`seconds=30`、`connections=1`，直接读取该站点 CDN 的真实资源测下行。站点静态资源 CDN 不开放匿名上传，上行统一使用 `upload/cloudflare-upload.conf`（`mode=upload`，向 Cloudflare `__up` 分块 POST）；每个下载配置里也写有同一个 `upload_url`，把 `mode=download` 改成 `mode=upload` 即可直接测上行。当前 v1.3.0 的 `mode=both` 会让下载阶段占满全部时长 / 流量额度、上行拿不到时间片，因此配置包拆成下行、上行两份独立配置。完整说明、校验结果与维护方法见 [`NetScope-confs/README.md`](NetScope-confs/README.md)。

---

## 快速开始

### Android 版

环境：JDK 17、Android SDK Platform 35、Gradle 8.7（或 Android Studio Ladybug+）。

```bash
cd NetScope
gradle wrapper --gradle-version 8.7   # 首次构建需先生成二进制 wrapper jar（未随仓库提交）
./gradlew assembleDebug      # Windows: gradlew.bat assembleDebug
./gradlew installDebug       # 安装到已连接的设备
```

也可以直接用 Android Studio 打开 `NetScope/` 目录构建，无需 wrapper jar。

产物：`NetScope/app/build/outputs/apk/debug/app-debug.apk`

本项目已编译出 `NetScope-v1.3.0-debug.apk`（约 19 MB，versionName 1.3 / versionCode 4，Debug 签名，minSdk 26 / targetSdk 35）；安装包不随源码提交，可从 GitHub Releases 下载，或按上述命令自行构建。真机需开启 USB 调试。

### HarmonyOS NEXT 版

环境：DevEco Studio 26.0.0.851+、HarmonyOS SDK 26.0.0。

```bash
cd NetScopeHarmony
ohpm install
hvigorw --mode module -p module=entry@default assembleHap --no-daemon
```

产物：`NetScopeHarmony/entry/build/default/outputs/default/entry-default-unsigned.hap`

真机安装必须先签名。在 DevEco 中打开：

> File → Project Structure → Project → Signing Configs → 勾选 **Automatically generate signature**（HarmonyOS 工程同时勾选 **Support HarmonyOS**）

已通过 DevEco 自动调试签名生成 `NetScope-v1.3.0-harmony-signed.hap`（约 380 KB），并在工程所有者的 Mate70 上验证过调试签名安装。安装包不随源码提交；**调试签名绑定特定设备 UDID，换设备需重新自动签名**。

### iOS 版

环境：macOS + Xcode 15 或更高版本，iOS 16.0+。

1. 用 Xcode 打开 `NetScopeiOS/NetScopeiOS.xcodeproj`。
2. 选中 target → **Signing & Capabilities**，选择你的 Team。
3. 点 **+ Capability**，添加 **Access WiFi Information**（读取 SSID 的必要条件）。
4. 选择模拟器或真机，点 Run。

命令行构建：

```bash
cd NetScopeiOS
xcodebuild -project NetScopeiOS.xcodeproj -scheme NetScopeiOS \
  -configuration Debug -sdk iphonesimulator CODE_SIGNING_ALLOWED=NO build
```

iOS 应用只能在 macOS + Xcode 上编译签名；本工程在 Windows 工作区生成，已做静态一致性检查但**未经 Xcode 编译验证**。

---

## 权限说明

| 平台        | 权限                                                | 用途                                  |
| --------- | ------------------------------------------------- | ----------------------------------- |
| Android   | `READ_PHONE_STATE`                                | 运营商、网络类型、信号强度                       |
| Android   | `ACCESS_FINE_LOCATION` / `ACCESS_COARSE_LOCATION` | 系统要求：读取 `CellInfo` 必须持有定位权限，应用不上传位置 |
| Android   | `ACCESS_WIFI_STATE` / `CHANGE_WIFI_STATE`         | Wi‑Fi 连接信息与热点扫描                     |
| Android   | `INTERNET`                                        | CONF 测速的真实 HTTP 上下行流量                  |
| Android   | `ACCESS_NETWORK_STATE`                            | 当前网络、链路带宽与 IPv4 / IPv6               |
| HarmonyOS | `ohos.permission.INTERNET`                        | CONF 测速的真实 HTTP 上下行流量                  |
| HarmonyOS | `ohos.permission.GET_NETWORK_INFO`                | 蜂窝制式、注册状态、信号、链路类型                |
| HarmonyOS | `ohos.permission.GET_WIFI_INFO`                   | Wi‑Fi 连接信息、特性位与扫描列表                 |
| iOS       | `NSLocationWhenInUseUsageDescription`             | iOS 13+ 读取 SSID 需「使用 App 期间」定位权限      |
| iOS       | Access WiFi Information capability                | entitlements 中的 `wifi-info`，与定位权限缺一不可  |

HarmonyOS 两项权限为 `system_grant`，安装时授予，无运行时弹窗。三个版本均**无需 Root / 系统签名 / 越狱**。

---

## 技术实现

**Android**

- `NetworkRepository.kt`：`TelephonyCallback` 持续接收网络类型、小区与信号变化；`TrafficStats` 做 1 秒吞吐量采样。
- `BandTables.kt`：NR / LTE 频段表，ARFCN → MHz → 频段号换算，处理 n77/n78 重叠。
- `SpeedConfig.kt` / `SpeedTester.kt`：CONF 解析、HTTP 流式测速、30 秒速率采样与连接类型识别。
- `NetworkViewModel.kt`：1 秒轮询聚合状态与趋势缓冲。
- Compose 四页：`ui/screens/CellularScreen.kt`、`WifiScreen.kt`、`SpeedTestScreen.kt`、`ProtocolsScreen.kt`。

**HarmonyOS NEXT**

- `@kit.TelephonyKit`：`radio.getRadioTech`、`getNetworkState`、`getSignalInformationSync`、`isNRSupported`，`data.getDefaultCellularDataSlotIdSync`。
- `@kit.ConnectivityKit`：`wifiManager.getLinkedInfo`、`getIpInfo`、`getScanInfoList`、`isFeatureSupported`。
- `@kit.NetworkKit`：`statistics.getCellularRxBytes/TxBytes`、`getIfaceRxBytes/TxBytes('wlan0')`。
- `ets/data/SpeedConfig.ets` / `SpeedTester.ets`：CONF 解析与 `requestInStream` 流式测速。
- `ets/data/BandTables.ets`、`ets/data/NetworkService.ets`、`ets/pages/Index.ets`。

**iOS**

- `NetworkService.swift`：`CTTelephonyNetworkInfo` 读取制式与运营商，`NWPathMonitor` 读取路径，`CNCopyCurrentNetworkInfo` 读取 SSID，`getifaddrs` 读取 IP。
- `BandTables.swift`：与 Android / HarmonyOS 同源的 NR/LTE 频段表与 ARFCN 换算。
- `SpeedConfig.swift` / `SpeedTester.swift`：CONF 解析与 `URLSession` 测速。
- `Views/`：`CellularView.swift`、`WifiView.swift`、`SpeedTestView.swift`、`ProtocolsView.swift` 四个 SwiftUI 页面。

---

## 能力边界（重要）

这些是系统公开 API 的限制，不是应用缺陷：

1. **无法读取基带完整支持频段列表**。应用展示的是当前驻网 / 扫描到的频段；完整列表属于调制解调器私有接口。华为 Mate 60 系列及以后的新机系统进一步不再开放相关底层 API，应用会提示限制并以「运营商 5A」标注网络。
2. **NSA 下 NR 小区不一定可见**。多数运营商在 EN‑DC 模式下只上报 LTE 服务小区。
3. **鸿蒙公开 API 不提供当前 NR‑ARFCN、Cell ID 或小区频段**，因此鸿蒙版的 5G 频段页采用手动输入 ARFCN 后本地推算，而不是伪装成直接读取。
4. **Wi‑Fi 能力没有独立的“支持列表”**。展示的是当前协商协议、AP 最高类别和特性位；能连上 Wi‑Fi 6/7 热点本身即说明终端支持对应协议。
5. **ARFCN 反推存在频段重叠**（如 n77 与 n78），代码优先取范围更窄的 n78，应以系统 `getBands()` 为准。
6. **热点扫描结果可能是系统缓存**；部分国产 ROM 限制后台扫描，列表为空时可手动刷新。
7. **Wi‑Fi MAC 随机化**：Android 6+ 通常只能读到 `02:00:00:00:00:00`。
8. **iOS 限制更多**：公开 API 不提供 NR-ARFCN、信号 dBm、实时流量、Wi‑Fi 协商协议、信道、链路速率与热点扫描；`NEHotspotHelper` 需向 Apple 单独申请授权。iOS 版将这些字段明确标为不可用，不使用私有 API。

---

## 目录结构

```text
.
├── NetScope/                       Android 工程
│   └── app/src/main/
│       ├── java/com/example/netscope/
│       │   ├── MainActivity.kt
│       │   ├── NetworkViewModel.kt
│       │   ├── data/               模型、频段表、系统 API 采集
│       │   └── ui/                 Compose 主题、组件、三个页面
│       └── AndroidManifest.xml
├── NetScopeHarmony/                纯血鸿蒙工程
│   ├── AppScope/                   应用级配置与资源
│   └── entry/src/main/
│       ├── module.json5
│       ├── ets/entryability/
│       ├── ets/data/               网络采集、频段表
│       ├── ets/pages/Index.ets     三个功能页
│       └── resources/
├── NetScopeiOS/                    iOS 工程（SwiftUI）
│   ├── NetScopeiOS.xcodeproj/
│   └── NetScopeiOS/
│       ├── NetworkService.swift     网络采集
│       ├── BandTables.swift         频段表与 ARFCN 换算
│       └── Views/                   三个功能页
├── .gitignore
└── README.md
```

各子目录内有更详细的 `README.md`。

---

## 上传处理说明

仓库已按以下方式清理，可直接公开：

- 根目录的 `screen-*.png` / `crop-*.png` 调试截图、`.tools/` 便携工具链、`NetScope/local.properties` 本机 SDK 路径均已被 `.gitignore` 排除。
- `NetScopeHarmony/build-profile.json5` 中的 `signingConfigs` 已清空为 `[]`。原始带签名的配置仅保存在本机忽略目录；需要真机调试时，在 DevEco 中重新勾选 **Automatically generate signature** 即可。
- `*.apk` / `*.hap` 安装包不进仓库，建议通过 GitHub Releases 分发。
- 项目暂未附带 `LICENSE`；如需开源，请自行添加合适许可证。

---

## 许可证

本项目暂未指定开源许可证。如需开源，请按需选择 MIT / Apache‑2.0 等并添加 `LICENSE` 文件。

---

## 状态

- Android 版：源码与 v1.3.0 Debug APK 已编译验证（CONF 测速、30 秒趋势、三色分级与信道强度图、5A 标注）。
- HarmonyOS NEXT 版：ArkTS 编译、v1.3.0 unsigned / signed HAP 打包均已验证；本次新增功能尚未回装 Mate70（需连接设备后 `hdc install`）。
- iOS 版：源码、工程配置与静态一致性检查已完成；当前 Windows 工作区无 Xcode，未编译、未真机运行。

安装包通过 [GitHub Releases](https://github.com/Bizzardwm70/NetScope-/releases) 分发（Android APK 与 HarmonyOS HAP）。
