package com.example.netscope.data

import android.annotation.SuppressLint
import android.content.Context
import android.net.ConnectivityManager
import android.net.LinkProperties
import android.net.NetworkCapabilities
import android.net.TrafficStats
import android.net.wifi.ScanResult
import android.net.wifi.WifiInfo
import android.net.wifi.WifiManager
import android.os.Build
import android.os.SystemClock
import android.telephony.CellInfo
import android.telephony.CellInfoCdma
import android.telephony.CellInfoGsm
import android.telephony.CellInfoLte
import android.telephony.CellInfoNr
import android.telephony.CellInfoTdscdma
import android.telephony.CellInfoWcdma
import android.telephony.CellIdentityCdma
import android.telephony.CellIdentityGsm
import android.telephony.CellIdentityLte
import android.telephony.CellIdentityNr
import android.telephony.CellIdentityTdscdma
import android.telephony.CellIdentityWcdma
import android.telephony.CellSignalStrengthLte
import android.telephony.CellSignalStrengthNr
import android.telephony.ServiceState
import android.telephony.SignalStrength
import android.telephony.TelephonyCallback
import android.telephony.TelephonyDisplayInfo
import android.telephony.TelephonyManager
import android.util.Log
import java.net.Inet4Address
import java.net.Inet6Address
import java.net.InetAddress
import java.net.NetworkInterface
import java.nio.ByteBuffer
import java.nio.ByteOrder
import java.util.concurrent.Executors

class NetworkRepository(context: Context) {

    private val app = context.applicationContext
    private val telephonyManager = app.getSystemService(Context.TELEPHONY_SERVICE) as TelephonyManager
    private val wifiManager = app.getSystemService(Context.WIFI_SERVICE) as WifiManager
    private val connectivityManager = app.getSystemService(Context.CONNECTIVITY_SERVICE) as ConnectivityManager
    private val executor = Executors.newSingleThreadExecutor()

    @Volatile
    private var displayInfo: TelephonyDisplayInfo? = null

    @Volatile
    private var cachedCells: List<CellInfo> = emptyList()

    @Volatile
    private var cachedSignal: SignalStrength? = null

    private var telephonyCallback: TelephonyCallback? = null

    // ---------------- 生命周期 ----------------

    @SuppressLint("MissingPermission")
    fun startMonitoring() {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.S || telephonyCallback != null) return
        val callback = object : TelephonyCallback(),
            TelephonyCallback.DisplayInfoListener,
            TelephonyCallback.CellInfoListener,
            TelephonyCallback.SignalStrengthsListener,
            TelephonyCallback.ServiceStateListener {

            override fun onDisplayInfoChanged(info: TelephonyDisplayInfo) {
                displayInfo = info
            }

            override fun onCellInfoChanged(cellInfo: MutableList<CellInfo>) {
                cachedCells = cellInfo.toList()
            }

            override fun onSignalStrengthsChanged(signalStrength: SignalStrength) {
                cachedSignal = signalStrength
            }

            override fun onServiceStateChanged(serviceState: ServiceState) = Unit
        }
        telephonyCallback = callback
        try {
            telephonyManager.registerTelephonyCallback(executor, callback)
        } catch (e: Exception) {
            Log.w(TAG, "registerTelephonyCallback failed", e)
            telephonyCallback = null
        }
    }

    fun stopMonitoring() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            telephonyCallback?.let { runCatching { telephonyManager.unregisterTelephonyCallback(it) } }
        }
        telephonyCallback = null
        executor.shutdownNow()
    }

    // ---------------- 蜂窝网络 ----------------

    @SuppressLint("MissingPermission")
    fun readCellular(): CellularInfo {
        val networkType = displayInfo?.networkType
            ?: if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
                telephonyManager.dataNetworkType
            } else {
                @Suppress("DEPRECATION") telephonyManager.networkType
            }
        val overrideType = displayInfo?.overrideNetworkType
            ?: TelephonyDisplayInfo.OVERRIDE_NETWORK_TYPE_NONE

        val cellsRaw = cachedCells.ifEmpty {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
                runCatching { telephonyManager.allCellInfo }.getOrDefault(emptyList())
            } else emptyList()
        }
        val cells = cellsRaw.mapNotNull { parseCell(it) }
            .sortedByDescending { if (it.serving) 1 else 0 }

        val signal = cachedSignal
            ?: if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
                runCatching { telephonyManager.signalStrength }.getOrNull()
            } else null

        val caps = activeCapabilities()
        val voiceType = runCatching { telephonyManager.voiceNetworkType }
            .getOrDefault(TelephonyManager.NETWORK_TYPE_UNKNOWN)

        val observed = cells.map { it.band }
            .filter { it.startsWith("n") || it.startsWith("B") }
            .distinct()
            .sorted()

        return CellularInfo(
            operator = runCatching { telephonyManager.networkOperatorName }.getOrDefault("—")
                .ifBlank { "—" },
            simOperator = runCatching { telephonyManager.simOperatorName }.getOrDefault("—")
                .ifBlank { "—" },
            actualNetwork = networkTypeName(networkType),
            displayNetwork = if (overrideType != TelephonyDisplayInfo.OVERRIDE_NETWORK_TYPE_NONE) {
                overrideNetworkName(overrideType)
            } else networkTypeName(networkType),
            overrideNetwork = overrideNetworkName(overrideType),
            voiceNetwork = networkTypeName(voiceType),
            roaming = runCatching { telephonyManager.isNetworkRoaming }.getOrDefault(false),
            simState = simStateName(runCatching { telephonyManager.simState }.getOrDefault(-1)),
            estimatedDownKbps = caps?.linkDownstreamBandwidthKbps?.takeIf { it > 0 },
            estimatedUpKbps = caps?.linkUpstreamBandwidthKbps?.takeIf { it > 0 },
            signal = readSignal(signal),
            cells = cells,
            observedBands = observed,
        )
    }

    private fun readSignal(signal: SignalStrength?): SignalInfo {
        if (signal == null) return SignalInfo()
        val nr = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            runCatching {
                signal.getCellSignalStrengths(CellSignalStrengthNr::class.java).firstOrNull()
            }.getOrNull()
        } else null
        val lte = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            runCatching {
                signal.getCellSignalStrengths(CellSignalStrengthLte::class.java).firstOrNull()
            }.getOrNull()
        } else null

        return SignalInfo(
            level = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
                runCatching { signal.level }.getOrNull()
            } else null,
            dbm = (nr?.dbm ?: lte?.dbm)?.takeIf {
                it != Int.MAX_VALUE && it != Int.MIN_VALUE && it != 0
            },
            nrRsrp = nr?.let { validOrNull(it.ssRsrp) },
            nrRsrq = nr?.let { validOrNull(it.ssRsrq) },
            nrSinr = nr?.let { validOrNull(it.ssSinr) },
            lteRsrp = lte?.let { validOrNull(it.rsrp) },
            lteRsrq = lte?.let { validOrNull(it.rsrq) },
            lteSinr = lte?.let { validOrNull(it.rssnr) },
            lteRssi = lte?.let { validOrNull(it.rssi) },
        )
    }

    private fun parseCell(cell: CellInfo): CellDisplay? {
        val serving = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            runCatching { cell.isRegistered }.getOrDefault(false)
        } else false

        return when (cell) {
            is CellInfoNr -> {
                val id = cell.cellIdentity as? CellIdentityNr ?: return null
                val s = cell.cellSignalStrength as? android.telephony.CellSignalStrengthNr
                val arfcn = id.nrarfcn.takeIf { it != Int.MAX_VALUE && it >= 0 }
                val fromArfcn = arfcn?.let { nrArfcnToBand(it) }
                val bandNumber = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) {
                    id.bands.firstOrNull()
                } else null
                val band = bandNumber?.let { "n$it" }
                    ?: fromArfcn?.let { "n${it.number}" }
                    ?: "NR"
                val frequency = when {
                    fromArfcn != null -> "${fromArfcn.dlStartMhz}–${fromArfcn.dlEndMhz} MHz (${fromArfcn.duplex})"
                    arfcn != null -> nrArfcnToFrequencyMhz(arfcn)?.let { formatMhz(it) } ?: "—"
                    else -> "—"
                }
                CellDisplay(
                    technology = "5G NR",
                    band = band,
                    frequency = frequency,
                    arfcn = arfcn,
                    pci = id.pci.takeIf { it >= 0 },
                    cellId = if (id.nci > 0) java.lang.Long.toHexString(id.nci).uppercase() else null,
                    plmn = plmn(id.mccString, id.mncString),
                    rsrp = s?.let { validOrNull(it.ssRsrp) },
                    rsrq = s?.let { validOrNull(it.ssRsrq) },
                    sinr = s?.let { validOrNull(it.ssSinr) },
                    serving = serving,
                )
            }

            is CellInfoLte -> {
                val id = cell.cellIdentity as? CellIdentityLte ?: return null
                val s = cell.cellSignalStrength as? android.telephony.CellSignalStrengthLte
                val bandNumber = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) {
                    id.bands.firstOrNull()
                } else null
                val def = bandNumber?.let { lteBandInfo(it) }
                CellDisplay(
                    technology = "4G LTE",
                    band = bandNumber?.let { "B$it" } ?: "LTE",
                    frequency = def?.let { "${it.dlStartMhz}–${it.dlEndMhz} MHz (${it.alias})" }
                        ?: id.earfcn.takeIf { it > 0 }?.let { "EARFCN $it" } ?: "—",
                    arfcn = id.earfcn.takeIf { it > 0 },
                    pci = id.pci.takeIf { it >= 0 },
                    cellId = id.ci.takeIf { it > 0 }?.toString(),
                    plmn = plmn(id.mccString, id.mncString),
                    rsrp = s?.let { validOrNull(it.rsrp) },
                    rsrq = s?.let { validOrNull(it.rsrq) },
                    sinr = s?.let { validOrNull(it.rssnr) },
                    rssi = s?.let { validOrNull(it.rssi) },
                    serving = serving,
                )
            }

            is CellInfoWcdma -> {
                val id = cell.cellIdentity as? CellIdentityWcdma ?: return null
                val s = cell.cellSignalStrength as? android.telephony.CellSignalStrengthWcdma
                CellDisplay(
                    technology = "3G WCDMA",
                    band = "UMTS",
                    frequency = "UTRAN FDD",
                    arfcn = id.uarfcn.takeIf { it > 0 },
                    pci = id.psc.takeIf { it >= 0 },
                    cellId = id.cid.takeIf { it > 0 }?.toString(),
                    plmn = plmn(
                        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) id.mccString else null,
                        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) id.mncString else null,
                    ),
                    rssi = s?.let { validOrNull(it.dbm) },
                    serving = serving,
                )
            }

            is CellInfoTdscdma -> {
                val id = cell.cellIdentity as? CellIdentityTdscdma ?: return null
                CellDisplay(
                    technology = "3G TD-SCDMA",
                    band = "UMTS TDD",
                    frequency = "UTRAN TDD",
                    pci = id.cpid.takeIf { it >= 0 },
                    cellId = id.cid.takeIf { it > 0 }?.toString(),
                    serving = serving,
                )
            }

            is CellInfoCdma -> {
                val id = cell.cellIdentity as? CellIdentityCdma ?: return null
                val s = cell.cellSignalStrength as? android.telephony.CellSignalStrengthCdma
                CellDisplay(
                    technology = "3G CDMA2000",
                    band = "1x / EV-DO",
                    frequency = "CDMA",
                    cellId = id.basestationId.takeIf { it > 0 }?.toString(),
                    rssi = s?.let { validOrNull(it.cdmaDbm) },
                    serving = serving,
                )
            }

            is CellInfoGsm -> {
                val id = cell.cellIdentity as? CellIdentityGsm ?: return null
                val s = cell.cellSignalStrength as? android.telephony.CellSignalStrengthGsm
                CellDisplay(
                    technology = "2G GSM",
                    band = "GSM",
                    frequency = id.arfcn.takeIf { it > 0 }?.let { "ARFCN $it" } ?: "—",
                    arfcn = id.arfcn.takeIf { it > 0 },
                    pci = id.bsic.takeIf { it >= 0 },
                    cellId = id.cid.takeIf { it > 0 }?.toString(),
                    plmn = plmn(
                        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) id.mccString else null,
                        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) id.mncString else null,
                    ),
                    rssi = s?.let { validOrNull(it.dbm) },
                    serving = serving,
                )
            }

            else -> null
        }
    }

    // ---------------- WiFi ----------------

    @SuppressLint("MissingPermission")
    fun readWifi(): WifiSnapshot {
        val info: WifiInfo? = runCatching { wifiManager.connectionInfo }.getOrNull()
        val connected = info != null && info.networkId >= 0 &&
            info.ssid != null && info.ssid != WifiManager.UNKNOWN_SSID

        val scanResults = runCatching { wifiManager.scanResults }.getOrDefault(emptyList())
        val currentAp = scanResults.firstOrNull {
            it.BSSID == info?.bssid || (info?.ssid != null && it.SSID == info.ssid)
        }
        val standardId = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) {
            info?.wifiStandard ?: ScanResult.WIFI_STANDARD_UNKNOWN
        } else ScanResult.WIFI_STANDARD_UNKNOWN

        val frequency = info?.frequency?.takeIf { it > 0 }
        val dhcp = runCatching { wifiManager.dhcpInfo }.getOrNull()

        val allAps = scanResults
            .filter { it.SSID != null && it.SSID.isNotBlank() }
            .map { ap ->
                ApInfo(
                    ssid = ap.SSID.trim('"').ifBlank { "<隐藏网络>" },
                    standard = standardName(standardIdOf(ap)),
                    band = bandOfFrequency(ap.frequency),
                    channel = channelOfFrequency(ap.frequency),
                    rssi = ap.level,
                    security = securityOf(ap.capabilities),
                )
            }
        val nearby = allAps.sortedByDescending { it.rssi }.take(8)

        val txLinkSpeed = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) {
            runCatching { info?.txLinkSpeedMbps }.getOrNull()?.takeIf { it > 0 }
        } else null

        return WifiSnapshot(
            connected = connected,
            ssid = info?.ssid?.trim('"')?.takeIf { it.isNotBlank() } ?: "未连接",
            bssid = info?.bssid ?: "—",
            standard = standardName(standardId),
            linkSpeedMbps = txLinkSpeed ?: info?.linkSpeed?.takeIf { it > 0 },
            frequencyMhz = frequency,
            band = frequency?.let { bandOfFrequency(it) } ?: "—",
            channel = frequency?.let { channelOfFrequency(it) },
            rssi = info?.rssi?.takeIf { it != Int.MIN_VALUE },
            security = securityOf(currentAp?.capabilities),
            ipAddress = info?.ipAddress?.let { formatIp(it) } ?: "—",
            gateway = dhcp?.gateway?.let { formatIp(it) } ?: "—",
            dns = listOfNotNull(dhcp?.dns1?.takeIf { it != 0 }?.let { formatIp(it) },
                dhcp?.dns2?.takeIf { it != 0 }?.let { formatIp(it) }),
            mac = info?.macAddress ?: "—",
            isWifiActive = activeCapabilities()?.hasTransport(NetworkCapabilities.TRANSPORT_WIFI) == true,
            has6GHzAp = scanResults.any { it.frequency in 5900..7125 } ||
                (frequency != null && frequency in 5900..7125),
            nearby = nearby,
            scanAll = allAps,
        )
    }

    /** 依据 wifiManager.isWifiStandardSupported() 枚举芯片组支持的协议 */
    fun readStandards(wifi: WifiSnapshot): List<StandardSupport> {
        fun supported(std: Int): Boolean? = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) {
            runCatching { wifiManager.isWifiStandardSupported(std) }.getOrNull()
        } else null

        val legacy = supported(ScanResult.WIFI_STANDARD_LEGACY)
        val n = supported(ScanResult.WIFI_STANDARD_11N)
        val ac = supported(ScanResult.WIFI_STANDARD_11AC)
        val ax = supported(ScanResult.WIFI_STANDARD_11AX)
        val be = if (Build.VERSION.SDK_INT >= 33) {
            supported(ScanResult.WIFI_STANDARD_11BE)
        } else null

        return listOf(
            StandardSupport("Wi-Fi 4", "802.11n", n, "2.4 / 5 GHz，MIMO-OFDM", wifi.standard.contains("Wi-Fi 4")),
            StandardSupport("Wi-Fi 5", "802.11ac", ac, "5 GHz，MU-MIMO / 256-QAM", wifi.standard.contains("Wi-Fi 5")),
            StandardSupport("Wi-Fi 6", "802.11ax", ax, "OFDMA / Target Wake Time", wifi.standard.contains("Wi-Fi 6")),
            StandardSupport(
                "Wi-Fi 6E",
                "802.11ax (6 GHz)",
                if (wifi.has6GHzAp) true else null,
                if (wifi.has6GHzAp) "已扫描到 6 GHz 热点" else "未扫描到 6 GHz 热点，无法确认",
                wifi.band == "6 GHz",
            ),
            StandardSupport(
                "Wi-Fi 7",
                "802.11be",
                be,
                if (Build.VERSION.SDK_INT >= 33) "Android 13+ 可查询芯片能力" else "需 Android 13 及以上",
                wifi.standard.contains("Wi-Fi 7"),
            ),
            StandardSupport("Legacy", "802.11a/b/g", legacy, "传统 Wi-Fi 协议", wifi.standard.contains("Legacy")),
        )
    }

    @SuppressLint("MissingPermission")
    fun requestWifiScan() {
        runCatching { @Suppress("DEPRECATION") wifiManager.startScan() }
    }

    private fun standardIdOf(scan: ScanResult): Int = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) {
        scan.wifiStandard
    } else ScanResult.WIFI_STANDARD_UNKNOWN

    // ---------------- 速率与连接 ----------------

    private var lastSampleAt = 0L
    private var lastMobileRx = 0L
    private var lastMobileTx = 0L
    private var lastWifiRx = 0L
    private var lastWifiTx = 0L

    /** 基于 TrafficStats 的 1 秒窗口实时吞吐量 */
    fun sampleThroughput(): Throughput {
        val now = SystemClock.elapsedRealtime()
        val mobileRx = TrafficStats.getMobileRxBytes()
        val mobileTx = TrafficStats.getMobileTxBytes()
        val totalRx = TrafficStats.getTotalRxBytes()
        val totalTx = TrafficStats.getTotalTxBytes()

        val wifiRx = if (mobileRx >= 0 && totalRx >= 0) (totalRx - mobileRx).coerceAtLeast(0) else -1
        val wifiTx = if (mobileTx >= 0 && totalTx >= 0) (totalTx - mobileTx).coerceAtLeast(0) else -1

        val previousAt = lastSampleAt
        val previousMobileRx = lastMobileRx
        val previousMobileTx = lastMobileTx
        val previousWifiRx = lastWifiRx
        val previousWifiTx = lastWifiTx

        lastSampleAt = now
        lastMobileRx = mobileRx
        lastMobileTx = mobileTx
        lastWifiRx = wifiRx
        lastWifiTx = wifiTx

        if (previousAt == 0L || now - previousAt < 700) return Throughput()
        val seconds = (now - previousAt) / 1000f
        if (seconds <= 0f) return Throughput()

        fun rate(current: Long, previous: Long): Float =
            if (current < 0 || previous < 0 || current < previous) 0f
            else (current - previous) * 8f / seconds / 1_000_000f

        return Throughput(
            mobileDownMbps = rate(mobileRx, previousMobileRx),
            mobileUpMbps = rate(mobileTx, previousMobileTx),
            wifiDownMbps = rate(wifiRx, previousWifiRx),
            wifiUpMbps = rate(wifiTx, previousWifiTx),
        )
    }

    private fun activeCapabilities(): NetworkCapabilities? {
        val network = connectivityManager.activeNetwork ?: return null
        return connectivityManager.getNetworkCapabilities(network)
    }

    /** 识别当前默认网络路径、IPv4/IPv6 与链路标注 */
    @SuppressLint("MissingPermission")
    fun readLinkInfo(
        cellular: CellularInfo,
        wifi: WifiSnapshot,
        profile: DeviceProfile = DeviceProfile(),
    ): LinkInfo {
        val network = connectivityManager.activeNetwork
        val caps = network?.let { connectivityManager.getNetworkCapabilities(it) }
        val props: LinkProperties? = network?.let { connectivityManager.getLinkProperties(it) }
        val iface = props?.interfaceName.orEmpty()

        val ipv4 = LinkedHashSet<String>()
        val ipv6 = LinkedHashSet<String>()
        fun addAddress(address: InetAddress?) {
            val host = address?.hostAddress ?: return
            if (address is Inet6Address) ipv6.add(host) else if (address is Inet4Address) ipv4.add(host)
        }
        props?.linkAddresses?.forEach { addAddress(it.address) }
        if (ipv4.isEmpty() && ipv6.isEmpty() && iface.isNotBlank()) {
            runCatching { NetworkInterface.getByName(iface)?.inetAddresses?.toList() }
                .getOrNull().orEmpty().forEach { addAddress(it) }
        }

        val transport = when {
            caps == null -> "未知"
            caps.hasTransport(NetworkCapabilities.TRANSPORT_WIFI) -> "Wi-Fi"
            caps.hasTransport(NetworkCapabilities.TRANSPORT_CELLULAR) -> "蜂窝移动数据"
            caps.hasTransport(NetworkCapabilities.TRANSPORT_USB) -> "USB 网络共享"
            caps.hasTransport(NetworkCapabilities.TRANSPORT_ETHERNET) -> "以太网"
            caps.hasTransport(NetworkCapabilities.TRANSPORT_BLUETOOTH) -> "蓝牙网络共享"
            caps.hasTransport(NetworkCapabilities.TRANSPORT_VPN) -> "VPN"
            caps.hasTransport(NetworkCapabilities.TRANSPORT_WIFI_AWARE) -> "Wi-Fi Aware"
            caps.hasTransport(NetworkCapabilities.TRANSPORT_SATELLITE) -> "卫星通信"
            else -> "其他网络"
        }
        val isUsbTether = caps?.hasTransport(NetworkCapabilities.TRANSPORT_USB) == true ||
            iface.startsWith("rndis") || iface.startsWith("usb")
        val reportedKbps = caps?.linkDownstreamBandwidthKbps?.takeIf { it > 0 }

        val detail = when {
            transport == "Wi-Fi" -> listOfNotNull(
                wifi.ssid.takeIf { wifi.connected && it != "未连接" },
                wifi.standard.takeIf { it != "—" }?.substringBefore(" ("),
                wifi.linkSpeedMbps?.let { "协商 $it Mbps" },
                wifi.channel?.let { "CH $it" },
            ).joinToString(" · ").ifBlank { "Wi-Fi" }

            transport == "蜂窝移动数据" -> when {
                profile.show5A -> profile.fiveALabel(cellular.operator, cellular.simOperator) +
                    " · 5G/4G 智能优选"
                profile.apiRestricted -> listOfNotNull(
                    cellular.operator.takeIf { it != "—" },
                    "5G/4G 智能优选",
                ).joinToString(" · ").ifBlank { "移动数据" }
                else -> listOfNotNull(
                    cellular.displayNetwork.takeIf { it != "—" },
                    cellular.operator.takeIf { it != "—" },
                    cellular.cells.filter { it.serving }.map { it.band }
                        .ifEmpty { cellular.observedBands }.take(3)
                        .joinToString("/").takeIf { it.isNotBlank() },
                ).joinToString(" · ").ifBlank { "移动数据" }
            }

            isUsbTether -> "USB 网络共享 · ${
                if (reportedKbps != null) "上报 ${reportedKbps / 1000} Mbps"
                else "USB 2.0 · 480 Mbps（总线规格）"
            }"

            transport == "以太网" -> "以太网 · ${
                if (reportedKbps != null) "上报 ${reportedKbps / 1000} Mbps"
                else "速率未上报"
            }"

            transport == "蓝牙网络共享" -> "蓝牙 PAN · 网络共享"
            transport == "VPN" -> "虚拟专用网络"
            else -> iface.ifBlank { "—" }
        }

        return LinkInfo(
            transport = transport,
            detail = detail,
            ipv4 = ipv4.toList(),
            ipv6 = ipv6.toList(),
            interfaceName = iface.ifBlank { null },
        )
    }

    // ---------------- 工具 ----------------

    private fun networkTypeName(type: Int): String = when (type) {
        TelephonyManager.NETWORK_TYPE_NR -> "5G NR"
        TelephonyManager.NETWORK_TYPE_LTE -> "4G LTE"
        TelephonyManager.NETWORK_TYPE_UMTS -> "3G UMTS"
        TelephonyManager.NETWORK_TYPE_HSDPA -> "3G HSDPA"
        TelephonyManager.NETWORK_TYPE_HSUPA -> "3G HSUPA"
        TelephonyManager.NETWORK_TYPE_HSPA -> "3G HSPA"
        TelephonyManager.NETWORK_TYPE_HSPAP -> "3G HSPA+"
        TelephonyManager.NETWORK_TYPE_TD_SCDMA -> "3G TD-SCDMA"
        TelephonyManager.NETWORK_TYPE_CDMA -> "3G CDMA2000 1x"
        TelephonyManager.NETWORK_TYPE_EVDO_0,
        TelephonyManager.NETWORK_TYPE_EVDO_A,
        TelephonyManager.NETWORK_TYPE_EVDO_B,
        TelephonyManager.NETWORK_TYPE_EHRPD -> "3G EV-DO"
        TelephonyManager.NETWORK_TYPE_1xRTT -> "2G 1xRTT"
        TelephonyManager.NETWORK_TYPE_GSM,
        TelephonyManager.NETWORK_TYPE_GPRS,
        TelephonyManager.NETWORK_TYPE_EDGE -> "2G GSM"
        TelephonyManager.NETWORK_TYPE_IWLAN -> "Wi-Fi 通话"
        else -> "未知 / 无服务"
    }

    private fun overrideNetworkName(type: Int): String = when (type) {
        TelephonyDisplayInfo.OVERRIDE_NETWORK_TYPE_NR_NSA -> "5G NSA (EN-DC)"
        TelephonyDisplayInfo.OVERRIDE_NETWORK_TYPE_NR_NSA_MMWAVE -> "5G NSA 毫米波"
        TelephonyDisplayInfo.OVERRIDE_NETWORK_TYPE_NR_ADVANCED -> "5G 增强 (5G+)"
        TelephonyDisplayInfo.OVERRIDE_NETWORK_TYPE_LTE_CA -> "4G LTE-A 载波聚合"
        TelephonyDisplayInfo.OVERRIDE_NETWORK_TYPE_LTE_ADVANCED_PRO -> "4G LTE-A Pro"
        else -> "—"
    }

    private fun simStateName(state: Int): String = when (state) {
        TelephonyManager.SIM_STATE_ABSENT -> "无 SIM 卡"
        TelephonyManager.SIM_STATE_PIN_REQUIRED -> "需要 PIN"
        TelephonyManager.SIM_STATE_PUK_REQUIRED -> "需要 PUK"
        TelephonyManager.SIM_STATE_NETWORK_LOCKED -> "网络锁定"
        TelephonyManager.SIM_STATE_READY -> "就绪"
        else -> "未知"
    }

    private fun validOrNull(value: Int): Int? =
        if (value == Int.MIN_VALUE || value == Int.MAX_VALUE || value == 0) null else value

    private fun plmn(mcc: String?, mnc: String?): String? =
        if (!mcc.isNullOrBlank() && !mnc.isNullOrBlank()) "$mcc-$mnc" else null

    private fun standardName(std: Int): String = when (std) {
        ScanResult.WIFI_STANDARD_11BE -> "Wi-Fi 7 (802.11be)"
        ScanResult.WIFI_STANDARD_11AX -> "Wi-Fi 6 (802.11ax)"
        ScanResult.WIFI_STANDARD_11AC -> "Wi-Fi 5 (802.11ac)"
        ScanResult.WIFI_STANDARD_11N -> "Wi-Fi 4 (802.11n)"
        ScanResult.WIFI_STANDARD_11AD -> "802.11ad"
        ScanResult.WIFI_STANDARD_LEGACY -> "Legacy (802.11a/b/g)"
        else -> "未知"
    }

    private fun bandOfFrequency(mhz: Int): String = when (mhz) {
        in 2400..2500 -> "2.4 GHz"
        in 4900..5900 -> "5 GHz"
        in 5900..7125 -> "6 GHz"
        in 57000..71000 -> "60 GHz"
        else -> "—"
    }

    private fun channelOfFrequency(mhz: Int): Int? = when (mhz) {
        in 2412..2472 -> (mhz - 2407) / 5
        2484 -> 14
        in 5000..5895 -> (mhz - 5000) / 5
        in 5955..7115 -> (mhz - 5950) / 5
        else -> null
    }

    private fun securityOf(capabilities: String?): String = when {
        capabilities == null -> "—"
        capabilities.contains("WPA3") -> "WPA3"
        capabilities.contains("WPA2") -> "WPA2"
        capabilities.contains("WPA") -> "WPA"
        capabilities.contains("WEP") -> "WEP"
        else -> "开放网络"
    }

    private fun formatIp(address: Int): String = if (address == 0) "—" else {
        val bytes = ByteBuffer.allocate(4).order(ByteOrder.LITTLE_ENDIAN).putInt(address).array()
        bytes.joinToString(".") { (it.toInt() and 0xFF).toString() }
    }

    companion object {
        private const val TAG = "NetScope"
    }
}
