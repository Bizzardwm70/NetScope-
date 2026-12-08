package com.example.netscope.ui.components

import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.horizontalScroll
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import com.example.netscope.data.ApInfo

/** 信号强弱三档：强 / 中 / 弱 */
enum class SignalGrade(val label: String) {
    STRONG("强"),
    MEDIUM("中"),
    WEAK("弱"),
}

/**
 * 三色分级阈值（行业常用口径）
 * - RSRP：≥ -90 dBm 强；-90 ~ -105 dBm 中；< -105 dBm 弱
 * - RSRQ：≥ -10 dB 强；-10 ~ -17 dB 中；< -17 dB 弱
 * - SINR：≥ 13 dB 强；0 ~ 13 dB 中；< 0 dB 弱
 * - RSSI：≥ -65 dBm 强；-65 ~ -85 dBm 中；< -85 dBm 弱
 * - Wi-Fi RSSI：≥ -60 dBm 强；-60 ~ -70 dBm 中；< -70 dBm 弱
 */
object SignalGrades {
    val StrongColor = Color(0xFF16A34A)
    val MediumColor = Color(0xFFF59E0B)
    val WeakColor = Color(0xFFEF4444)
    val UnknownColor = Color(0xFF94A3B8)

    fun rsrp(value: Int?): SignalGrade? = grade(value, -90, -105)
    fun rsrq(value: Int?): SignalGrade? = grade(value, -10, -17)
    fun sinr(value: Int?): SignalGrade? = grade(value, 13, 0)
    fun rssi(value: Int?): SignalGrade? = grade(value, -65, -85)
    fun wifiRssi(value: Int?): SignalGrade? = grade(value, -60, -70)

    private fun grade(value: Int?, high: Int, low: Int): SignalGrade? = when {
        value == null -> null
        value >= high -> SignalGrade.STRONG
        value >= low -> SignalGrade.MEDIUM
        else -> SignalGrade.WEAK
    }

    fun color(grade: SignalGrade?): Color = when (grade) {
        SignalGrade.STRONG -> StrongColor
        SignalGrade.MEDIUM -> MediumColor
        SignalGrade.WEAK -> WeakColor
        null -> UnknownColor
    }
}

/** 一条带三色等级标记的信号指标 */
@Composable
fun SignalMetricRow(
    label: String,
    value: Int?,
    unit: String,
    gradeOf: (Int?) -> SignalGrade?,
) {
    val grade = gradeOf(value)
    val tone = SignalGrades.color(grade)
    Row(
        modifier = Modifier.fillMaxWidth(),
        verticalAlignment = Alignment.CenterVertically,
        horizontalArrangement = Arrangement.SpaceBetween,
    ) {
        Text(
            text = label,
            fontSize = 13.sp,
            color = MaterialTheme.colorScheme.onSurfaceVariant,
            modifier = Modifier.weight(1f),
        )
        Row(
            verticalAlignment = Alignment.CenterVertically,
            horizontalArrangement = Arrangement.spacedBy(8.dp),
        ) {
            Text(
                text = value?.let { "$it $unit" } ?: "—",
                fontSize = 13.sp,
                fontWeight = FontWeight.Medium,
                color = tone,
            )
            Box(
                modifier = Modifier
                    .width(30.dp)
                    .background(tone.copy(alpha = 0.14f), RoundedCornerShape(6.dp))
                    .padding(vertical = 2.dp),
                contentAlignment = Alignment.Center,
            ) {
                Text(
                    text = grade?.label ?: "—",
                    fontSize = 10.sp,
                    fontWeight = FontWeight.Medium,
                    color = tone,
                )
            }
        }
    }
}

/** 三色图例 */
@Composable
fun SignalLegend() {
    Row(
        modifier = Modifier.fillMaxWidth(),
        horizontalArrangement = Arrangement.spacedBy(16.dp),
    ) {
        listOf(
            SignalGrade.STRONG to SignalGrades.StrongColor,
            SignalGrade.MEDIUM to SignalGrades.MediumColor,
            SignalGrade.WEAK to SignalGrades.WeakColor,
        ).forEach { (grade, color) ->
            Row(verticalAlignment = Alignment.CenterVertically) {
                Box(
                    modifier = Modifier
                        .width(10.dp)
                        .height(10.dp)
                        .background(color, RoundedCornerShape(3.dp)),
                )
                Text(
                    text = grade.label,
                    fontSize = 11.sp,
                    color = MaterialTheme.colorScheme.onSurfaceVariant,
                    modifier = Modifier.padding(start = 5.dp),
                )
            }
        }
    }
}

/**
 * Wi-Fi 信道强度图。
 * 按频段分组，同一信道取扫描到的最强 AP，柱子高度映射 RSSI，颜色映射强中弱。
 */
@Composable
fun ChannelStrengthChart(
    aps: List<ApInfo>,
    currentChannel: Int?,
) {
    val grouped = aps
        .mapNotNull { ap -> ap.channel?.let { ch -> Triple(ap.band, ch, ap.rssi) } }
        .groupBy { it.first }
        .filter { it.key != "—" }

    if (grouped.isEmpty()) {
        Text(
            text = "暂无信道数据，请开启 Wi-Fi 与定位后重新扫描",
            fontSize = 12.sp,
            color = MaterialTheme.colorScheme.onSurfaceVariant,
        )
        return
    }

    grouped.forEach { (band, entries) ->
        Text(
            text = band,
            fontSize = 12.sp,
            fontWeight = FontWeight.Bold,
            color = MaterialTheme.colorScheme.primary,
            modifier = Modifier.padding(top = 8.dp, bottom = 4.dp),
        )
        Row(
            modifier = Modifier
                .fillMaxWidth()
                .horizontalScroll(rememberScrollState()),
            horizontalArrangement = Arrangement.spacedBy(6.dp),
            verticalAlignment = Alignment.Bottom,
        ) {
            entries
                .groupBy { it.second }
                .mapValues { (_, list) -> list.maxOf { it.third } }
                .toList()
                .sortedBy { it.first }
                .forEach { (channel, rssi) ->
                    ChannelBar(
                        channel = channel,
                        rssi = rssi,
                        current = currentChannel == channel,
                    )
                }
        }
    }
}

@Composable
private fun ChannelBar(channel: Int, rssi: Int, current: Boolean) {
    val grade = SignalGrades.wifiRssi(rssi)
    val tone = SignalGrades.color(grade)
    val barHeight = (((rssi + 100).coerceIn(0, 75) / 75f) * 78f).coerceAtLeast(9f).dp
    Column(
        horizontalAlignment = Alignment.CenterHorizontally,
        verticalArrangement = Arrangement.Bottom,
    ) {
        Text(
            text = rssi.toString(),
            fontSize = 9.sp,
            color = tone,
        )
        Box(
            modifier = Modifier
                .width(22.dp)
                .height(barHeight)
                .background(
                    color = if (current) tone else tone.copy(alpha = 0.78f),
                    shape = RoundedCornerShape(topStart = 4.dp, topEnd = 4.dp),
                )
                .then(
                    if (current) {
                        Modifier.border(
                            width = 1.dp,
                            color = MaterialTheme.colorScheme.primary,
                            shape = RoundedCornerShape(topStart = 4.dp, topEnd = 4.dp),
                        )
                    } else Modifier
                ),
        )
        Text(
            text = channel.toString(),
            fontSize = 9.sp,
            color = if (current) MaterialTheme.colorScheme.primary
            else MaterialTheme.colorScheme.onSurfaceVariant,
        )
    }
}
