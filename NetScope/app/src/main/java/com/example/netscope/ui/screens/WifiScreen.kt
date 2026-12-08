package com.example.netscope.ui.screens

import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.PaddingValues
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.itemsIndexed
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.filled.Check
import androidx.compose.material.icons.filled.Close
import androidx.compose.material.icons.filled.QuestionMark
import androidx.compose.material3.HorizontalDivider
import androidx.compose.material3.Icon
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.vector.ImageVector
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import com.example.netscope.data.StandardSupport
import com.example.netscope.data.Throughput
import com.example.netscope.data.WifiSnapshot
import com.example.netscope.ui.components.ChannelStrengthChart
import com.example.netscope.ui.components.InfoCard
import com.example.netscope.ui.components.InfoRow
import com.example.netscope.ui.components.MetricTile
import com.example.netscope.ui.components.NoteText
import com.example.netscope.ui.components.SectionTitle
import com.example.netscope.ui.components.SignalGrades
import com.example.netscope.ui.components.SignalLegend
import com.example.netscope.ui.components.SignalMetricRow
import com.example.netscope.ui.components.ToneBadge
import java.util.Locale

@Composable
fun WifiScreen(
    wifi: WifiSnapshot,
    standards: List<StandardSupport>,
    throughput: Throughput,
) {
    LazyColumn(
        modifier = Modifier.fillMaxSize(),
        contentPadding = PaddingValues(horizontal = 16.dp, vertical = 12.dp),
        verticalArrangement = Arrangement.spacedBy(8.dp),
    ) {
        item {
            InfoCard {
                Row(
                    modifier = Modifier.fillMaxWidth(),
                    verticalAlignment = Alignment.CenterVertically,
                    horizontalArrangement = Arrangement.SpaceBetween,
                ) {
                    Column(modifier = Modifier.weight(1f)) {
                        Text(
                            text = wifi.ssid,
                            fontSize = 22.sp,
                            fontWeight = FontWeight.Bold,
                        )
                        Text(
                            text = if (wifi.connected) "已连接" else "未连接 Wi-Fi",
                            fontSize = 12.sp,
                            color = MaterialTheme.colorScheme.onSurfaceVariant,
                        )
                    }
                    ToneBadge(
                        text = wifi.standard,
                        tone = if (wifi.connected) MaterialTheme.colorScheme.primary
                        else MaterialTheme.colorScheme.outline,
                    )
                }
                InfoRow("频段 / 信道", if (wifi.channel != null) "${wifi.band} · CH ${wifi.channel}" else wifi.band)
                InfoRow("频率", wifi.frequencyMhz?.let { "$it MHz" } ?: "—")
                InfoRow("BSSID", wifi.bssid)
                SignalMetricRow("信号强度", wifi.rssi, "dBm") { SignalGrades.wifiRssi(it) }
                InfoRow("安全协议", wifi.security)
            }
        }

        item {
            SectionTitle("连接速率")
            InfoCard {
                Row(
                    modifier = Modifier.fillMaxWidth(),
                    horizontalArrangement = Arrangement.spacedBy(8.dp),
                ) {
                    MetricTile(
                        label = "协商链路速率",
                        value = wifi.linkSpeedMbps?.toString() ?: "—",
                        unit = "Mbps",
                        modifier = Modifier.weight(1f),
                    )
                    MetricTile(
                        label = "实时下行",
                        value = throughput.wifiDownMbps.f1(),
                        unit = "Mbps",
                        modifier = Modifier.weight(1f),
                    )
                }
                Row(
                    modifier = Modifier.fillMaxWidth(),
                    horizontalArrangement = Arrangement.spacedBy(8.dp),
                ) {
                    MetricTile(
                        label = "实时上行",
                        value = throughput.wifiUpMbps.f1(),
                        unit = "Mbps",
                        modifier = Modifier.weight(1f),
                    )
                    MetricTile(
                        label = "6 GHz 热点",
                        value = if (wifi.has6GHzAp) "已发现" else "未发现",
                        modifier = Modifier.weight(1f),
                    )
                }
                NoteText("协商速率是 phy 层瞬时速率，不等于实际吞吐；实时速率由总流量减去移动数据流量估算。")
            }
        }

        item {
            SectionTitle("网络参数")
            InfoCard {
                InfoRow("IP 地址", wifi.ipAddress)
                InfoRow("网关", wifi.gateway)
                InfoRow("DNS", wifi.dns.joinToString(", ").ifBlank { "—" })
                InfoRow("MAC 地址", wifi.mac)
                NoteText("Android 6.0 起应用读取到的 MAC 通常为随机化地址 02:00:00:00:00:00。")
            }
        }

        item {
            SectionTitle("手机支持的 Wi-Fi 协议")
            InfoCard {
                standards.forEach { standard ->
                    SupportRow(standard)
                }
                NoteText("协议支持情况通过 WifiManager.isWifiStandardSupported() 查询芯片能力，需要 Android 11 及以上。")
            }
        }

        item {
            SectionTitle(
                text = "Wi-Fi 信道强度图",
                trailing = { ToneBadge("按频段 · 同信道取最强", tone = SignalGrades.StrongColor) },
            )
            InfoCard {
                ChannelStrengthChart(aps = wifi.scanAll, currentChannel = wifi.channel)
                HorizontalDivider(color = MaterialTheme.colorScheme.outlineVariant)
                SignalLegend()
                NoteText("柱子高度对应 RSSI（-100 ~ -25 dBm，越高越强），颜色按强 / 中 / 弱三色分级；" +
                    "描边柱为当前连接信道。同一信道存在多个 AP 时取其中最强值。")
            }
        }

        item {
            SectionTitle("附近热点（按信号强度）")
        }

        itemsIndexed(wifi.nearby) { _, ap ->
            InfoCard {
                Row(
                    modifier = Modifier.fillMaxWidth(),
                    verticalAlignment = Alignment.CenterVertically,
                    horizontalArrangement = Arrangement.SpaceBetween,
                ) {
                    Text(
                        text = ap.ssid,
                        fontWeight = FontWeight.Medium,
                        fontSize = 14.sp,
                        modifier = Modifier.weight(1f),
                    )
                    Text(
                        text = "${ap.rssi} dBm",
                        fontSize = 12.sp,
                        fontWeight = FontWeight.Medium,
                        color = SignalGrades.color(SignalGrades.wifiRssi(ap.rssi)),
                    )
                }
                Row(
                    modifier = Modifier.fillMaxWidth(),
                    horizontalArrangement = Arrangement.spacedBy(6.dp),
                ) {
                    ToneBadge(ap.standard)
                    ToneBadge(ap.band)
                    ap.channel?.let { ToneBadge("CH $it") }
                    ToneBadge(ap.security)
                }
            }
        }

        item {
            if (wifi.error != null) {
                InfoCard {
                    Text(
                        text = "读取失败：${wifi.error}",
                        color = MaterialTheme.colorScheme.error,
                        fontSize = 13.sp,
                    )
                }
            }
            NoteText("扫描热点在 Android 10+ 需要定位权限；若列表为空，请确认已开启 Wi-Fi 与定位。")
        }
    }
}

@Composable
private fun SupportRow(standard: StandardSupport) {
    Row(
        modifier = Modifier
            .fillMaxWidth()
            .padding(vertical = 5.dp),
        verticalAlignment = Alignment.CenterVertically,
    ) {
        val icon: ImageVector = when (standard.supported) {
            true -> Icons.Default.Check
            false -> Icons.Default.Close
            null -> Icons.Default.QuestionMark
        }
        val tint: Color = when (standard.supported) {
            true -> MaterialTheme.colorScheme.primary
            false -> MaterialTheme.colorScheme.error
            null -> MaterialTheme.colorScheme.outline
        }
        Icon(
            imageVector = icon,
            contentDescription = null,
            tint = tint,
            modifier = Modifier
                .size(20.dp)
                .padding(end = 8.dp),
        )
        Column(modifier = Modifier.weight(1f)) {
            Text(
                text = "${standard.name}   ${standard.ieee}",
                fontSize = 14.sp,
                fontWeight = FontWeight.Medium,
            )
            Text(
                text = standard.note,
                fontSize = 11.sp,
                color = MaterialTheme.colorScheme.onSurfaceVariant,
            )
        }
        if (standard.active) ToneBadge("使用中")
    }
}

private fun Float.f1(): String = String.format(Locale.getDefault(), "%.1f", this)
