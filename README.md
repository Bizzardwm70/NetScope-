# NetScope — 网络频谱仪

> 查看 5G / 4G / 3G 频段、实时连接速率与 Wi‑Fi 协议能力的原生工具，提供 **Android** 与 **HarmonyOS NEXT（纯血鸿蒙）** 双版本。

![Kotlin](https://img.shields.io/badge/Kotlin-2.0.21-7F52FF?logo=kotlin\&logoColor=white)



![ArkTS](https://img.shields.io/badge/ArkTS-HarmonyOS%20NEXT-0A59F7)

![Android](https://img.shields.io/badge/Android-API%2026%2B-3DDC84?logo=android\&logoColor=white)

![HarmonyOS](https://img.shields.io/badge/HarmonyOS-26.0.0-0A59F7)

本仓库包含两个**相互独立**的工程，代码不共享、不依赖 Android 兼容层：

| 目录                                     | 平台             | 技术栈                                        | 包名                             |
| -------------------------------------- | -------------- | ------------------------------------------ | ------------------------------ |
| [`NetScope/`](NetScope/)               | Android 8.0+   | Kotlin 2.0.21 + Jetpack Compose Material 3 | `com.example.netscope`         |
| [`NetScopeHarmony/`](NetScopeHarmony/) | HarmonyOS NEXT | ArkTS + DevEco Stage 模型                    | `com.example.netscope.harmony` |

两个应用都只读取系统公开的网络状态接口，**不联网、不上传任何数据**。

---

## 功能对比

| 功能                   | Android 版                                       | HarmonyOS NEXT 版                            |
| -------------------- | ----------------------------------------------- | ------------------------------------------- |
| 蜂窝制式、运营商、PLMN、注册状态   | 支持                                              | 支持                                          |
| 5G SA / NSA（EN‑DC）识别 | `TelephonyDisplayInfo` 判定                       | `nsaState` + 无线制式判定                         |
| NR‑ARFCN 与频段         | 自动读取 `getNrarfcn()`，按 3GPP TS 38.101 反推频段       | 手动输入 ARFCN，本地按同一栅格推算                        |
| 信号质量                 | RSRP / RSRQ / SINR / RSSI                       | 各制式信号格数与 dBm                                |
| 实时上下行速率              | `TrafficStats`，1 秒窗口                            | `@kit.NetworkKit` statistics，1 秒窗口          |
| Wi‑Fi 协议能力           | `isWifiStandardSupported()` 检测 Wi‑Fi 4/5/6/6E/7 | 当前协商标准 + AP 最高类别 + `isFeatureSupported` 特性位 |
| Wi‑Fi 链路信息           | 频段、信道、协商速率、安全协议、IP/DNS、附近热点                     | 频段、频率、信道带宽、协商速率、RSSI、IP/DNS、附近热点            |
| 5G → 3G 协议科普         | 5G NR / 4G LTE / 3G WCDMA·TD‑SCDMA·CDMA2000     | 同左，含代际演进关系                                  |

三个页面：**蜂窝网络**、**Wi‑Fi 协议**、**通信协议**。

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

本项目已编译出 `NetScope-v1.0-debug.apk`（19 MB，Debug 签名，minSdk 26 / targetSdk 35）；安装包不随源码提交，可从 GitHub Releases 下载，或按上述命令自行构建。真机需开启 USB 调试。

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

已通过 DevEco 自动调试签名生成 `NetScope-v1.0-harmony-signed.hap`（193 KB），并在工程所有者的 Mate70 上成功安装启动。安装包不随源码提交；**调试签名绑定特定设备 UDID，换设备需重新自动签名**。

---

## 权限说明

| 平台        | 权限                                                | 用途                                  |
| --------- | ------------------------------------------------- | ----------------------------------- |
| Android   | `READ_PHONE_STATE`                                | 运营商、网络类型、信号强度                       |
| Android   | `ACCESS_FINE_LOCATION` / `ACCESS_COARSE_LOCATION` | 系统要求：读取 `CellInfo` 必须持有定位权限，应用不上传位置 |
| Android   | `ACCESS_WIFI_STATE` / `CHANGE_WIFI_STATE`         | Wi‑Fi 连接信息与热点扫描                     |
| Android   | `ACCESS_NETWORK_STATE`                            | 当前网络与链路带宽                           |
| HarmonyOS | `ohos.permission.GET_NETWORK_INFO`                | 蜂窝制式、注册状态、信号                        |
| HarmonyOS | `ohos.permission.GET_WIFI_INFO`                   | Wi‑Fi 连接信息、特性位与扫描列表                 |

HarmonyOS 两项权限为 `system_grant`，安装时授予，无运行时弹窗。两个版本均**无需 Root / 系统签名**。

---

## 技术实现

**Android**

- `NetworkRepository.kt`：`TelephonyCallback` 持续接收网络类型、小区与信号变化；`TrafficStats` 做 1 秒吞吐量采样。
- `BandTables.kt`：NR / LTE 频段表，ARFCN → MHz → 频段号换算，处理 n77/n78 重叠。
- `NetworkViewModel.kt`：1 秒轮询聚合状态。
- Compose 三页：`ui/screens/CellularScreen.kt`、`WifiScreen.kt`、`ProtocolsScreen.kt`。

**HarmonyOS NEXT**

- `@kit.TelephonyKit`：`radio.getRadioTech`、`getNetworkState`、`getSignalInformationSync`、`isNRSupported`，`data.getDefaultCellularDataSlotIdSync`。
- `@kit.ConnectivityKit`：`wifiManager.getLinkedInfo`、`getIpInfo`、`getScanInfoList`、`isFeatureSupported`。
- `@kit.NetworkKit`：`statistics.getCellularRxBytes/TxBytes`、`getIfaceRxBytes/TxBytes('wlan0')`。
- `ets/data/BandTables.ets`、`ets/data/NetworkService.ets`、`ets/pages/Index.ets`。

---

## 能力边界（重要）

这些是系统公开 API 的限制，不是应用缺陷：

1. **无法读取基带完整支持频段列表**。应用展示的是当前驻网 / 扫描到的频段；完整列表属于调制解调器私有接口。
2. **NSA 下 NR 小区不一定可见**。多数运营商在 EN‑DC 模式下只上报 LTE 服务小区。
3. **鸿蒙公开 API 不提供当前 NR‑ARFCN、Cell ID 或小区频段**，因此鸿蒙版的 5G 频段页采用手动输入 ARFCN 后本地推算，而不是伪装成直接读取。
4. **Wi‑Fi 能力没有独立的“支持列表”**。展示的是当前协商协议、AP 最高类别和特性位；能连上 Wi‑Fi 6/7 热点本身即说明终端支持对应协议。
5. **ARFCN 反推存在频段重叠**（如 n77 与 n78），代码优先取范围更窄的 n78，应以系统 `getBands()` 为准。
6. **热点扫描结果可能是系统缓存**；部分国产 ROM 限制后台扫描，列表为空时可手动刷新。
7. **Wi‑Fi MAC 随机化**：Android 6+ 通常只能读到 `02:00:00:00:00:00`。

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

- Android 版：源码与 Debug APK 已编译验证。
- HarmonyOS NEXT 版：源码、HAP 打包与 Mate70 真机安装启动均已验证。
