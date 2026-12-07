package com.example.netscope.ui.screens

import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.PaddingValues
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import com.example.netscope.data.CellularInfo
import com.example.netscope.ui.components.InfoCard
import com.example.netscope.ui.components.InfoRow
import com.example.netscope.ui.components.NoteText
import com.example.netscope.ui.components.SectionTitle
import com.example.netscope.ui.components.ToneBadge

private data class Protocol(
    val title: String,
    val subtitle: String,
    val rows: List<Pair<String, String>>,
    val bands: String,
)

@Composable
fun ProtocolsScreen(info: CellularInfo) {
    val protocols = listOf(
        Protocol(
            title = "5G NR",
            subtitle = "3GPP Release 15 / 16 / 17 · 2019 起商用",
            rows = listOf(
                "空口" to "NR-OFDM（CP-OFDM / DFT-s-OFDM）",
                "信道编码" to "LDPC（数据）/ Polar（控制）",
                "多天线" to "大规模 MIMO、波束赋形",
                "双工方式" to "FDD / TDD",
                "频率范围" to "FR1 Sub-6 GHz / FR2 毫米波",
                "组网模式" to "SA 独立组网 / NSA EN-DC 双连接",
                "关键能力" to "网络切片、URLLC、eMBB",
            ),
            bands = "中国常见：n1 / n3 / n8 / n28 / n41 / n78 / n79",
        ),
        Protocol(
            title = "4G LTE / LTE-A",
            subtitle = "3GPP Release 8 ~ 14 · 2009 起商用",
            rows = listOf(
                "下行多址" to "OFDMA",
                "上行多址" to "SC-FDMA",
                "信道编码" to "Turbo Code",
                "增强技术" to "MIMO、载波聚合 CA、256-QAM",
                "双工方式" to "FDD / TDD",
                "峰值速率" to "Cat.4 150 Mbps ~ Cat.20 2 Gbps",
                "语音方案" to "VoLTE / CSFB",
            ),
            bands = "中国常见：B1 / B3 / B5 / B8 / B20 / B28 / B34 / B38 / B39 / B40 / B41",
        ),
        Protocol(
            title = "3G UMTS / HSPA",
            subtitle = "3GPP Release 99 / 5 / 7 · WCDMA、TD-SCDMA",
            rows = listOf(
                "空口" to "WCDMA（FDD）/ TD-SCDMA（TDD）",
                "信道编码" to "卷积码 / Turbo Code",
                "演进" to "HSDPA → HSUPA → HSPA+（DC-HSPA+）",
                "调制" to "QPSK / 16-QAM / 64-QAM",
                "核心网" to "电路交换（语音）+ 分组交换（数据）",
            ),
            bands = "中国常见：B1 / B5 / B8（WCDMA）、B34 / B39（TD-SCDMA）",
        ),
        Protocol(
            title = "3G CDMA2000",
            subtitle = "3GPP2 · 1x / EV-DO Rev.A / Rev.B",
            rows = listOf(
                "空口" to "CDMA 1x / HDR（EV-DO）",
                "双工方式" to "FDD",
                "语音" to "1x 电路交换",
                "数据" to "EV-DO 分组交换，峰值 3.1 / 14.7 Mbps",
                "状态" to "运营商已逐步退网",
            ),
            bands = "中国常见：BC0（800 MHz）",
        ),
    )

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
                            text = info.displayNetwork,
                            fontSize = 24.sp,
                            fontWeight = FontWeight.Bold,
                            color = MaterialTheme.colorScheme.primary,
                        )
                        Text("当前通信制式", fontSize = 12.sp, color = MaterialTheme.colorScheme.onSurfaceVariant)
                    }
                    ToneBadge(info.actualNetwork)
                }
                InfoRow("数据承载", info.actualNetwork)
                InfoRow("语音承载", info.voiceNetwork)
                InfoRow("运营商标识", info.overrideNetwork)
                NoteText(
                    if (info.actualNetwork.contains("LTE") && info.displayNetwork.contains("5G")) {
                        "当前为 NSA 模式：控制面锚定在 LTE，用户面可能叠加 NR 频段，因此实际接入显示为 4G 而界面显示 5G。"
                    } else {
                        "SA 模式下数据面与信令面都由 NR 承载；NSA 模式下由 LTE 锚定、NR 作为辅载波。"
                    }
                )
            }
        }

        item {
            SectionTitle("已观测频段")
            InfoCard {
                if (info.observedBands.isEmpty()) {
                    Text("暂无频段数据，请授予定位权限并稍候刷新。", fontSize = 13.sp)
                } else {
                    Row(
                        modifier = Modifier.fillMaxWidth(),
                        horizontalArrangement = Arrangement.spacedBy(6.dp),
                    ) {
                        info.observedBands.forEach { ToneBadge(it) }
                    }
                }
                NoteText("这里显示的是当前实际观测到的服务/邻区频段，并不等同于基带芯片支持的全部频段。")
            }
        }

        item { SectionTitle("5G → 3G 通信协议") }

        protocols.forEach { protocol ->
            item { ProtocolCard(protocol) }
        }

        item {
            SectionTitle("说明")
            InfoCard {
                NoteText(
                    "Android 公开 API 不提供读取基带完整支持频段列表的能力。本页展示的是当前驻网/扫描到的频段，" +
                        "以及 5G NR、4G LTE 和 3G 的标准协议要点。完整频段表需读取调制解调器私有接口（通常需系统签名或 Root）。"
                )
            }
        }
    }
}

@Composable
private fun ProtocolCard(protocol: Protocol) {
    InfoCard {
        Text(text = protocol.title, fontSize = 17.sp, fontWeight = FontWeight.Bold)
        Text(
            text = protocol.subtitle,
            fontSize = 11.sp,
            color = MaterialTheme.colorScheme.onSurfaceVariant,
        )
        Column(verticalArrangement = Arrangement.spacedBy(6.dp)) {
            protocol.rows.forEach { (label, value) -> InfoRow(label, value) }
        }
        NoteText(protocol.bands)
    }
}
