# NetScope iOS

NetScope 网络频谱仪的 iOS 版本。SwiftUI + Swift 5，部署目标 iOS 16.0，无第三方依赖；网络状态读取仅用公开 API，测速功能会向 CONF 配置的服务器发送真实 HTTP 流量。

> **重要**：iOS 的系统沙盒比 Android / HarmonyOS NEXT 严格得多。频段号、NR-ARFCN、信号 dBm、实时流量速率、Wi-Fi 协商协议与信道这些信息，Apple **没有向第三方 App 开放公开 API**。本版本只呈现系统真正允许读取的数据，并在界面中逐项标明不可用项——不生成伪数据，也不使用会导致 App Store 拒审的私有 API。

## 三平台能力对比

| 能力 | Android | HarmonyOS NEXT | iOS |
|------|---------|----------------|-----|
| 网络制式 / 代际 | ✅ | ✅ | ✅ CoreTelephony |
| 5G SA / NSA 识别 | ✅ | ✅ | ✅ NR / NRNSA 常量 |
| 运营商 / MCC / MNC | ✅ | ✅ | ✅ CTCarrier |
| 信号强度 dBm / RSRP / RSRQ / SINR | ✅ 三色分级 | ✅ 三色分级（部分手动） | ⚠️ 手动输入三色分级 |
| NR-ARFCN / 频段号 | ✅ 自动读取 | ⚠️ 手动推算 | ⚠️ 手动推算 |
| 实时上下行速率 | ✅ TrafficStats | ✅ statistics | ❌ 不开放 |
| Wi-Fi 协商协议 | ✅ | ✅ | ❌ 不开放 |
| Wi-Fi 频段 / 信道 | ✅ 自动 + 信道强度图 | ✅ 自动 + 信道强度图 | ⚠️ 手动录入信道强度图 |
| Wi-Fi 热点扫描 | ✅ | ✅ | ❌ 需特殊授权 |
| SSID / BSSID | ✅ | ✅ | ⚠️ 需定位权限 |
| IP / 子网掩码 | ✅ | ✅ | ✅ getifaddrs |

## 功能

### 蜂窝网络
- 当前代际、数据路径、注册服务数量与连接状态
- 完整制式名称与 CoreTelephony 原始标识
- 运营商名称、MCC、MNC、国家码
- **NR 频段推算**：输入 NR-ARFCN，按 3GPP TS 38.104 频率栅格本地计算中心频率与频段号，含 n77/n78 重叠频段取窄范围的处理
- **信号三色评估**：手动输入 RSRP / RSRQ / SINR，按绿强 / 黄中 / 红弱阈值即时分级
- 实时速率与系统信号值明确标注为不提供

### Wi-Fi
- 连接状态、SSID、BSSID、IP 地址、子网掩码、数据路径
- 定位权限未授予时给出配置指引
- **Wi‑Fi 信道强度图**：手动录入信道与 RSSI，柱状图按绿强 / 黄中 / 红弱分级
- 协商协议、信道、频段、链路速率明确标注为系统不提供

### 测速
- 导入 `.conf` 文件或粘贴 CONF 文本，也可设置时长 / 流量上限 / 方向 / 测速地址；默认无限制流量
- `URLSession` 流式下载与分块上传，显示实时上下行速率与近 30 秒趋势
- 标注 IPv4 / IPv6、Wi-Fi 名称、蜂窝运营商 / 制式、以太网 / USB 2.0 480 Mbps 总线规格；系统未开放的协商速率与频段明确标出

### 通信协议
- 当前识别出的制式与代际
- 5G NR（SA / NSA-EN-DC）、4G LTE、3G WCDMA·CDMA2000 技术要点
- 1G→5G 代际演进
- 三平台能力对比

## 构建

需要在 **macOS + Xcode 15 或更高版本** 上构建。iOS 应用无法在 Windows / Linux 上编译或签名，因此本工程在当前 Windows 工作区**未做 Xcode 编译验证**；Swift 源码、工程配置和 Info.plist 已做静态一致性检查。

1. 用 Xcode 打开 `NetScopeiOS.xcodeproj`。
2. 选中 `NetScopeiOS` target → **Signing & Capabilities**，选择你的 Team（个人 Apple ID 也可以用于真机调试）。
3. 在同一页面点 **+ Capability**，添加 **Access WiFi Information**。这一步会在 entitlements 中写入 `com.apple.developer.networking.wifi-info`，是读取 SSID 的前提。
4. 选择 iPhone 16 / 你的真机，点 Run。

命令行构建：

```bash
cd NetScopeiOS
xcodebuild -project NetScopeiOS.xcodeproj \
  -scheme NetScopeiOS \
  -configuration Debug \
  -sdk iphonesimulator \
  CODE_SIGNING_ALLOWED=NO \
  build
```

导出 IPA 需要在 Xcode 中选择 **Product → Archive → Distribute App**，并配置分发证书与描述文件。

## 权限

- `NSLocationWhenInUseUsageDescription`：iOS 13 起，读取 SSID 需要"使用 App 期间"定位权限。信息仅在本机显示。
- **Access WiFi Information capability**：与定位权限缺一不可，否则 `CNCopyCurrentNetworkInfo` 返回空。
- 不需要网络、蓝牙、通讯录、相册等任何其他权限。

## 技术实现

| 文件 | 职责 |
|------|------|
| `NetworkService.swift` | CoreTelephony 制式与运营商、`NWPathMonitor` 路径、`CNCopyCurrentNetworkInfo` SSID、`getifaddrs` IP |
| `BandTables.swift` | NR/LTE 频段表与 ARFCN→频率换算，与 Android / HarmonyOS 版本同源 |
| `Models.swift` | 数据快照与能力说明模型 |
| `SpeedConfig.swift` | CONF 解析 / 生成、测速结果模型、`getifaddrs` IPv4/IPv6 读取 |
| `SpeedTester.swift` | `URLSession` 流式测速引擎 |
| `Views/Components.swift` | 主题、卡片、信息行、状态横幅，以及三色分级、信道强度图组件 |
| `Views/CellularView.swift` | 蜂窝网络页 |
| `Views/WifiView.swift` | Wi-Fi 页 |
| `Views/SpeedTestView.swift` | 测速页 |
| `Views/ProtocolsView.swift` | 通信协议页 |
| `Resources/Info.plist` | 权限声明与启动配置 |

## 三色信号分级与 Wi‑Fi 信道强度图

三端统一采用 **绿 = 强 / 黄 = 中 / 红 = 弱**，阈值如下：

| 指标 | 强（绿） | 中（黄） | 弱（红） |
| --- | --- | --- | --- |
| RSRP | ≥ -90 dBm | -90 ~ -105 dBm | < -105 dBm |
| RSRQ | ≥ -10 dB | -10 ~ -17 dB | < -17 dB |
| SINR | ≥ 13 dB | 0 ~ 13 dB | < 0 dB |
| RSSI（蜂窝） | ≥ -65 dBm | -65 ~ -85 dBm | < -85 dBm |
| RSSI（Wi‑Fi） | ≥ -60 dBm | -60 ~ -70 dBm | < -70 dBm |

iOS 无法读取这些原始测量值，因此提供手动输入即时分级：蜂窝页的 RSRP / RSRQ / SINR，以及 Wi‑Fi 页的信道 RSSI 柱状图。阈值为行业常用口径，仅供参考。

## 能力边界说明

以下数据 iOS 公开 API 确实无法提供，界面中明确标为"不可用"：

- 当前 NR-ARFCN 与频段号：只能手动输入推算
- RSRP / RSRQ / SINR 等信号测量值
- 实时上下行流量速率
- 小区 ID、PLMN 列表、载波聚合状态
- Wi-Fi 协商标准（Wi-Fi 4/5/6/6E/7）、信道、频段、带宽、链路速率、RSSI
- 附近 Wi-Fi 热点扫描（`NEHotspotHelper` 需向 Apple 单独申请授权）

## 目录结构

```
NetScopeiOS/
├── NetScopeiOS.xcodeproj/
│   └── project.pbxproj
├── NetScopeiOS/
│   ├── NetScopeiOSApp.swift
│   ├── Models.swift
│   ├── NetworkService.swift
│   ├── BandTables.swift
│   ├── Views/
│   │   ├── Components.swift
│   │   ├── ContentView.swift
│   │   ├── CellularView.swift
│   │   ├── WifiView.swift
│   │   └── ProtocolsView.swift
│   └── Resources/
│       ├── Info.plist
│       └── Assets.xcassets/
└── README.md
```

## 与其他版本的关系

本仓库同时包含 Android 与 HarmonyOS NEXT 版本：

- Android：`../NetScope/`
- HarmonyOS NEXT：`../NetScopeHarmony/`
- GitHub：https://github.com/Bizzardwm70/NetScope-

三个版本共用同一套频段表与能力边界说明，功能差异来自各平台公开 API 的开放程度。「运营商 5A」标注仅适用于华为 Mate 60 系列及以后的纯血鸿蒙设备（含卓易通转译安卓版与鸿蒙原生版），iOS 不涉及。
