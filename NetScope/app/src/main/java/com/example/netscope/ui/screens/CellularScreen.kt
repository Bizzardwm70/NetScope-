package com.example.netscope.ui.screens

import androidx.compose.foundation.horizontalScroll
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.PaddingValues
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.itemsIndexed
import androidx.compose.foundation.rememberScrollState
import androidx.compose.material3.HorizontalDivider
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import com.example.netscope.data.CellDisplay
import com.example.netscope.data.CellularInfo
import com.example.netscope.data.DeviceProfile
import com.example.netscope.data.Throughput
import com.example.netscope.ui.components.InfoCard
import com.example.netscope.ui.components.InfoRow
import com.example.netscope.ui.components.MetricTile
import com.example.netscope.ui.components.SectionTitle
import com.example.netscope.ui.components.SignalGrades
import com.example.netscope.ui.components.SignalLegend
import com.example.netscope.ui.components.SignalMetricRow
import com.example.netscope.ui.components.ToneBadge
import java.util.Locale

@Composable
fun CellularScreen(
    info: CellularInfo,
    throughput: Throughput,
    profile: DeviceProfile = DeviceProfile(),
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
                    Column {
                        Text(
                            text = if (profile.show5A) {
                                profile.fiveALabel(info.operator, info.simOperator)
                            } else info.displayNetwork,
                            fontSize = 26.sp,
                            fontWeight = FontWeight.Bold,
                            color = MaterialTheme.colorScheme.primary,
                        )
                        Text(
                            text = if (profile.show5A) DeviceProfile.FIVE_A_NOTE else "当前数据网络",
                            fontSize = 12.sp,
                            color = MaterialTheme.colorScheme.onSurfaceVariant,
                        )
                    }
                    ToneBadge(
                        text = if (profile.show5A) "5A 网络" else if (info.roaming) "漫游中" else "本地网络",
                        tone = if (info.roaming) MaterialTheme.colorScheme.error else MaterialTheme.colorScheme.primary,
                    )
                }
                InfoRow("运营商", info.operator)
                InfoRow("SIM 运营商", info.simOperator)
                if (!profile.apiRestricted) {
                    InfoRow("实际接入", info.actualNetwork)
                    InfoRow("语音网络", info.voiceNetwork)
                    InfoRow("运营商标识", info.overrideNetwork)
                }
                InfoRow("SIM 状态", info.simState)
            }
        }

        if (profile.apiRestricted) {
            item {
                InfoCard {
                    Text(
                        text = "系统 API 限制",
                        fontWeight = FontWeight.Bold,
                        fontSize = 14.sp,
                        color = MaterialTheme.colorScheme.primary,
                    )
                    Text(
                        text = DeviceProfile.API_NOTICE,
                        fontSize = 12.sp,
                        lineHeight = 18.sp,
                        color = MaterialTheme.colorScheme.onSurfaceVariant,
                    )
                    if (profile.viaDroidBox || profile.isHarmonyNext) {
                        Text(
                            text = "当前运行于纯血鸿蒙" +
                                if (profile.viaDroidBox) "卓易通转译环境" else "原生环境",
                            fontSize = 11.sp,
                            color = MaterialTheme.colorScheme.onSurfaceVariant,
                        )
                    }
                }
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
                        label = "估计下行带宽",
                        value = info.estimatedDownKbps?.let { (it / 1000f).f1() } ?: "—",
                        unit = "Mbps",
                        modifier = Modifier.weight(1f),
                    )
                    MetricTile(
                        label = "估计上行带宽",
                        value = info.estimatedUpKbps?.let { (it / 1000f).f1() } ?: "—",
                        unit = "Mbps",
                        modifier = Modifier.weight(1f),
                    )
                }
                Row(
                    modifier = Modifier.fillMaxWidth(),
                    horizontalArrangement = Arrangement.spacedBy(8.dp),
                ) {
                    MetricTile(
                        label = "实时下行",
                        value = throughput.mobileDownMbps.f1(),
                        unit = "Mbps",
                        modifier = Modifier.weight(1f),
                    )
                    MetricTile(
                        label = "实时上行",
                        value = throughput.mobileUpMbps.f1(),
                        unit = "Mbps",
                        modifier = Modifier.weight(1f),
                    )
                }
            }
        }

        if (!profile.apiRestricted) {
        item {
            SectionTitle(
                text = "信号质量",
                trailing = { ToneBadge("三色分级", tone = SignalGrades.StrongColor) },
            )
            InfoCard {
                InfoRow("信号等级", info.signal.level?.let { "$it / 4" } ?: "—")
                SignalMetricRow("参考 RSSI", info.signal.dbm, "dBm") { SignalGrades.rssi(it) }
                SignalMetricRow("NR SS-RSRP", info.signal.nrRsrp, "dBm") { SignalGrades.rsrp(it) }
                SignalMetricRow("NR SS-RSRQ", info.signal.nrRsrq, "dB") { SignalGrades.rsrq(it) }
                SignalMetricRow("NR SS-SINR", info.signal.nrSinr, "dB") { SignalGrades.sinr(it) }
                SignalMetricRow("LTE RSRP", info.signal.lteRsrp, "dBm") { SignalGrades.rsrp(it) }
                SignalMetricRow("LTE RSRQ", info.signal.lteRsrq, "dB") { SignalGrades.rsrq(it) }
                SignalMetricRow("LTE SINR", info.signal.lteSinr, "dB") { SignalGrades.sinr(it) }
                SignalMetricRow("LTE RSSI", info.signal.lteRssi, "dBm") { SignalGrades.rssi(it) }
                HorizontalDivider(color = MaterialTheme.colorScheme.outlineVariant)
                SignalLegend()
            }
        }

        item {
            SectionTitle("小区与频段（${info.cells.size}）")
        }

        itemsIndexed(info.cells) { _, cell ->
            CellCard(cell)
        }

        item {
            if (info.observedBands.isNotEmpty()) {
                SectionTitle("已观测频段")
                InfoCard {
                    Row(
                        modifier = Modifier
                            .fillMaxWidth()
                            .horizontalScroll(rememberScrollState()),
                        horizontalArrangement = Arrangement.spacedBy(6.dp),
                    ) {
                        info.observedBands.forEach { ToneBadge(it) }
                    }
                }
            }
        }
        }

        item {
            if (info.error != null) {
                InfoCard {
                    Text(
                        text = "读取失败：${info.error}",
                        color = MaterialTheme.colorScheme.error,
                        fontSize = 13.sp,
                    )
                }
            }
        }
    }
}

@Composable
private fun CellCard(cell: CellDisplay) {
    InfoCard {
        Row(
            modifier = Modifier.fillMaxWidth(),
            verticalAlignment = Alignment.CenterVertically,
            horizontalArrangement = Arrangement.SpaceBetween,
        ) {
            Text(
                text = "${cell.technology}  ·  ${cell.band}",
                fontWeight = FontWeight.Bold,
                fontSize = 15.sp,
            )
            if (cell.serving) ToneBadge("服务小区")
        }
        InfoRow("频率范围", cell.frequency)
        if (cell.arfcn != null) InfoRow("ARFCN / EARFCN", cell.arfcn.toString())
        if (cell.pci != null) InfoRow("物理小区 ID", cell.pci.toString())
        if (cell.cellId != null) InfoRow("小区 ID", cell.cellId!!)
        if (cell.plmn != null) InfoRow("PLMN", cell.plmn!!)
        if (cell.rsrp != null) {
            SignalMetricRow("RSRP", cell.rsrp, "dBm") { SignalGrades.rsrp(it) }
        }
        if (cell.rsrq != null) {
            SignalMetricRow("RSRQ", cell.rsrq, "dB") { SignalGrades.rsrq(it) }
        }
        if (cell.sinr != null) {
            SignalMetricRow("SINR", cell.sinr, "dB") { SignalGrades.sinr(it) }
        }
        if (cell.rssi != null) {
            SignalMetricRow("RSSI", cell.rssi, "dBm") { SignalGrades.rssi(it) }
        }
    }
}

private fun Float.f1(): String = String.format(Locale.getDefault(), "%.1f", this)
