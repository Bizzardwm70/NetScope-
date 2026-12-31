# NetScope 网络频谱仪

> 已编译好的安装包：`NetScope-v1.3.0-debug.apk`（约 19 MB，versionName 1.3 / versionCode 4，Debug 签名，Android 8.0 / API 26 及以上）。直接传到手机安装即可，无需再编译。

一个用 Kotlin + Jetpack Compose (Material 3) 编写的 Android 应用，用于查看：

1. **5G 网络频段与连接速率** — 当前 NR / LTE 小区、NR-ARFCN、反推频段号与频率范围、RSRP/RSRQ/SINR（绿强 / 黄中 / 红弱三色分级）、系统估计带宽与 1 秒窗口实时吞吐量。
2. **手机支持的 Wi-Fi 协议** — 通过 `WifiManager.isWifiStandardSupported()` 检测 Wi-Fi 4/5/6/6E/7 芯片能力，并显示当前连接的协商速率、频段、信道、安全协议、附近热点与 **Wi-Fi 信道强度图**。
3. **CONF 配置测速** — 导入 `.conf` 文件或粘贴 CONF 内容，也可在设置中配置测速时长、流量上限、方向与并发；默认无限制流量，可随时停止。显示实时上下行、近 30 秒趋势、IPv4/IPv6、Wi-Fi 名称与协商速率、USB 2.0 480 Mbps 等链路标注、蜂窝运营商/制式/频段。
4. **5G 到 3G 的通信协议** — 当前制式（SA/NSA/LTE/3G）识别，以及 5G NR、4G LTE/LTE-A、3G WCDMA/TD-SCDMA、CDMA2000 的协议要点和实测频段。

## 一、编译方法

环境要求：

- JDK 17
- Android SDK Platform 35（Android 15）+ Build Tools
- Android Studio Ladybug 或更新版本（或用命令行 Gradle 8.7）

方式 A — Android Studio：

1. `File > Open` 选择本目录 `NetScope/`
2. 等待 Gradle Sync 完成（首次会下载依赖）
3. 连接手机或启动模拟器，点击 Run

方式 B — 命令行：

```bash
./gradlew assembleDebug      # Windows 用 gradlew.bat assembleDebug
./gradlew installDebug       # 安装到已连接的设备
```

产物路径：`app/build/outputs/apk/debug/app-debug.apk`

真机需要打开「开发者选项 → USB 调试」。

## 二、权限

安装后首次打开会申请：

| 权限 | 用途 |
| --- | --- |
| `READ_PHONE_STATE` | 读取运营商、数据网络类型、信号强度 |
| `ACCESS_FINE_LOCATION` / `ACCESS_COARSE_LOCATION` | 读取小区信息 `CellInfo`（Android 强制要求） |
| `ACCESS_WIFI_STATE` / `CHANGE_WIFI_STATE` | 读取连接信息、扫描附近热点 |
| `ACCESS_NETWORK_STATE` | 读取当前网络与链路估计带宽 |

这些权限均为运行时/普通权限，无需 Root。定位权限仅用于满足系统对 `CellInfo` 的访问限制，应用不上传位置。

## 三、技术实现要点

- **5G 频段反推**：`CellIdentityNr.getNrarfcn()` → 按 3GPP TS 38.101 全球频率栅格换算 MHz → 匹配 NR_BANDS 表（n1/n3/n28/n41/n78/n79/n258…）。若系统直接上报 `getBands()` 则优先使用。
- **SA / NSA 判定**：`TelephonyDisplayInfo.getOverrideNetworkType()`。`OVERRIDE_NETWORK_TYPE_NR_NSA` 表示 LTE 锚定的非独立组网；`NR_ADVANCED` 表示增强 5G（含毫米波/载波聚合品牌标识）。
- **Wi-Fi 协议检测**：`WifiManager.isWifiStandardSupported(ScanResult.WIFI_STANDARD_*)`（API 30+），Wi-Fi 7 需要 API 33+；6 GHz 支持通过扫描结果中是否存在 5.9–7.1 GHz 热点辅助判断。
- **实时速率**：`TrafficStats` 采样，1 秒窗口计算 Mbps；移动数据与 Wi-Fi 分别统计。链路带宽来自 `NetworkCapabilities.getLinkDownstreamBandwidthKbps()`，Wi-Fi 协商速率来自 `WifiInfo.getLinkSpeed()`。

## 四、三色信号分级与 Wi‑Fi 信道强度图

全部信号指标统一用 **绿 = 强 / 黄 = 中 / 红 = 弱** 标注，阈值如下：

| 指标 | 强（绿） | 中（黄） | 弱（红） |
| --- | --- | --- | --- |
| RSRP | ≥ -90 dBm | -90 ~ -105 dBm | < -105 dBm |
| RSRQ | ≥ -10 dB | -10 ~ -17 dB | < -17 dB |
| SINR | ≥ 13 dB | 0 ~ 13 dB | < 0 dB |
| RSSI（蜂窝） | ≥ -65 dBm | -65 ~ -85 dBm | < -85 dBm |
| RSSI（Wi‑Fi） | ≥ -60 dBm | -60 ~ -70 dBm | < -70 dBm |

- 蜂窝页的「信号质量」区和每个小区卡片中的 RSRP / RSRQ / SINR / RSSI 均同时显示数值与三色等级标记。
- Wi‑Fi 页新增「Wi‑Fi 信道强度图」：按 2.4 / 5 / 6 GHz 分组，同一信道取扫描到的最强 AP，柱子高度映射 RSSI（-100 ~ -25 dBm），颜色表示强弱，描边柱为当前连接信道。
- 阈值为行业常用口径，不同厂商实现略有差异，仅供参考。

## 五、能力边界（重要）

Android 公开 API 存在以下限制，不是代码缺陷：

- **无法读取基带完整支持频段列表**。应用展示的是当前驻网/扫描到的频段。完整列表属于调制解调器私有接口，通常需要系统签名或 Root。
- **NSA 下 NR 小区不一定可见**。多数运营商在 EN-DC 模式下只上报 LTE 服务小区，5G 辅载波信息可能被隐藏。
- **ARFCN 反推频段存在重叠**。例如 n77 与 n78 频率范围重叠，代码优先选择范围更窄的 n78；应以系统 `getBands()` 为准。
- **Wi-Fi MAC 随机化**。Android 6+ 通常只能读到 `02:00:00:00:00:00`。
- **部分国产 ROM 限制后台扫描热点**，列表为空时请手动刷新。
- **华为 Mate 60 系列及以后的新机系统不再开放相关 API 接口**：当应用在纯血鸿蒙（HarmonyOS NEXT / 5+）上通过卓易通转译运行时，蜂窝页与测速页会提示该限制，并标注「运营商 5A」（如「中国联通 5A」）；下方说明「5A 是 5G 和 4G 智能优选网络」。相关底层参数（NR-ARFCN、RSRP/RSRQ/SINR、小区频段）不再显示。

## 六、目录结构

```
NetScope/
├── app/src/main/java/com/example/netscope/
│   ├── MainActivity.kt                  # 入口、权限申请、四个 Tab 导航
│   ├── NetworkViewModel.kt              # 1 秒轮询与状态汇总
│   ├── data/
│   │   ├── Models.kt                    # 数据模型
│   │   ├── DeviceProfile.kt             # 华为 Mate60+ / 纯血鸿蒙 / 卓易通与 5A 识别
│   │   ├── BandTables.kt                # NR/LTE 频段表 + ARFCN 换算
│   │   ├── NetworkRepository.kt         # 系统 API 采集层、链路与 IP 识别
│   │   ├── SpeedConfig.kt               # CONF 解析与生成
│   │   └── SpeedTester.kt               # HTTP 流式测速引擎
│   └── ui/
│       ├── theme/                       # Material 3 主题
│       ├── components/Common.kt         # 通用卡片/指标组件
│       ├── components/SignalGrade.kt    # 三色分级、信号指标行、信道强度图
│       ├── components/SpeedTrendChart.kt # 30 秒速率趋势图
│       └── screens/                     # 蜂窝 / WiFi / 测速 / 协议 四个页面
└── app/src/main/AndroidManifest.xml
```
