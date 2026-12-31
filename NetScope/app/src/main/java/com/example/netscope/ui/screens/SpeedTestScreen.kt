package com.example.netscope.ui.screens

import androidx.activity.compose.rememberLauncherForActivityResult
import androidx.activity.result.contract.ActivityResultContracts
import androidx.compose.foundation.background
import androidx.compose.foundation.clickable
import androidx.compose.foundation.horizontalScroll
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.PaddingValues
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material3.Button
import androidx.compose.material3.ButtonDefaults
import androidx.compose.material3.FilterChip
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.OutlinedButton
import androidx.compose.material3.OutlinedTextField
import androidx.compose.material3.Text
import androidx.compose.material3.TextButton
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableIntStateOf
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.text.font.FontFamily
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import com.example.netscope.UiState
import com.example.netscope.data.DeviceProfile
import com.example.netscope.data.SpeedConfig
import com.example.netscope.data.SpeedPhase
import com.example.netscope.ui.components.InfoCard
import com.example.netscope.ui.components.InfoRow
import com.example.netscope.ui.components.MetricTile
import com.example.netscope.ui.components.SectionTitle
import com.example.netscope.ui.components.SignalGrades
import com.example.netscope.ui.components.SignalMetricRow
import com.example.netscope.ui.components.SpeedTrendChart
import com.example.netscope.ui.components.ToneBadge
import java.util.Locale

@Composable
fun SpeedTestScreen(
    state: UiState,
    onConfigChange: (SpeedConfig) -> Unit,
    onStart: (SpeedConfig) -> Unit,
    onStop: () -> Unit,
    onApplyConf: (String) -> SpeedConfig,
) {
    val context = LocalContext.current
    val config = state.speedConfig
    val result = state.speedResult
    val running = result.phase in setOf(SpeedPhase.DOWNLOAD, SpeedPhase.UPLOAD)

    var confText by remember { mutableStateOf(SpeedConfig.toConf(config)) }
    var confError by remember { mutableStateOf("") }
    var configTab by remember { mutableIntStateOf(0) }
    var showServer by remember { mutableStateOf(false) }
    var customSeconds by remember { mutableStateOf("") }
    var customMb by remember { mutableStateOf("") }

    LaunchedEffect(config) {
        confText = SpeedConfig.toConf(config)
    }

    val filePicker = rememberLauncherForActivityResult(ActivityResultContracts.OpenDocument()) { uri ->
        if (uri == null) return@rememberLauncherForActivityResult
        val text = runCatching {
            context.contentResolver.openInputStream(uri)?.bufferedReader()?.use { it.readText() }.orEmpty()
        }.getOrDefault("")
        confText = text
        val parsed = onApplyConf(text)
        confError = parsed.errors.joinToString("\n")
        configTab = 1
    }

    fun commit(next: SpeedConfig) {
        confError = ""
        onConfigChange(next)
    }

    val activeDown = if (running) result.downMbps else state.trend.lastOrNull()?.downMbps ?: 0f
    val activeUp = if (running) result.upMbps else state.trend.lastOrNull()?.upMbps ?: 0f
    val totalMb = (result.downBytes + result.upBytes) / 1_000_000f

    LazyColumn(
        modifier = Modifier.fillMaxSize(),
        contentPadding = PaddingValues(horizontal = 16.dp, vertical = 12.dp),
        verticalArrangement = Arrangement.spacedBy(10.dp),
    ) {
        item {
            InfoCard {
                Row(
                    modifier = Modifier.fillMaxWidth(),
                    horizontalArrangement = Arrangement.SpaceBetween,
                    verticalAlignment = Alignment.CenterVertically,
                ) {
                    ToneBadge(state.link.transport)
                    val phaseText = when (result.phase) {
                        SpeedPhase.DOWNLOAD -> "下载测速中"
                        SpeedPhase.UPLOAD -> "上传测速中"
                        SpeedPhase.FINISHED -> "已完成"
                        SpeedPhase.STOPPED -> "已停止"
                        SpeedPhase.ERROR -> "失败"
                        SpeedPhase.IDLE -> if (config.unlimited) "无限制流量" else "已设置上限"
                    }
                    val phaseColor = when (result.phase) {
                        SpeedPhase.ERROR -> MaterialTheme.colorScheme.error
                        SpeedPhase.DOWNLOAD, SpeedPhase.UPLOAD -> DownBlue
                        else -> MaterialTheme.colorScheme.primary
                    }
                    ToneBadge(phaseText, phaseColor)
                }
                Row(
                    modifier = Modifier.fillMaxWidth(),
                    horizontalArrangement = Arrangement.spacedBy(8.dp),
                ) {
                    MetricTile("实时下行", activeDown.f1(), "Mbps", Modifier.weight(1f))
                    MetricTile("实时上行", activeUp.f1(), "Mbps", Modifier.weight(1f))
                }
                InfoRow("本次流量", String.format(Locale.getDefault(), "%.1f MB", totalMb))
                InfoRow("已用时长", "${result.elapsedSec.f1()} s")
                InfoRow(
                    "测速上限",
                    buildString {
                        if (config.durationSec > 0) append("${config.durationSec} 秒")
                        if (config.durationSec > 0 && config.limitMb > 0) append(" · ")
                        if (config.limitMb > 0) append("${config.limitMb} MB")
                        if (isEmpty()) append("无限制")
                    },
                )
                if (result.error != null) {
                    Text(
                        text = result.error ?: "",
                        fontSize = 12.sp,
                        color = MaterialTheme.colorScheme.error,
                    )
                }
                Button(
                    onClick = {
                        if (running) onStop() else onStart(config)
                    },
                    modifier = Modifier.fillMaxWidth(),
                    shape = RoundedCornerShape(12.dp),
                    colors = ButtonDefaults.buttonColors(
                        containerColor = if (running) MaterialTheme.colorScheme.error
                        else DownBlue,
                    ),
                ) {
                    Text(if (running) "停止测速" else "开始测速", fontWeight = FontWeight.SemiBold)
                }
            }
        }

        item {
            InfoCard {
                SpeedTrendChart(state.trend)
            }
        }

        item {
            SectionTitle("网络环境")
            InfoCard {
                InfoRow("连接方式", state.link.transport)
                InfoRow("链路标注", state.link.detail)
                InfoRow("IPv4", state.link.ipv4.joinToString(", ").ifBlank { "—" })
                InfoRow("IPv6", state.link.ipv6.joinToString(", ").ifBlank { "—" })
                state.link.interfaceName?.let { InfoRow("网络接口", it) }

                if (state.link.transport == "Wi-Fi") {
                    InfoRow("Wi-Fi 名称", state.wifi.ssid)
                    InfoRow("协商速率", state.wifi.linkSpeedMbps?.let { "$it Mbps" } ?: "—")
                    InfoRow("协议 / 信道", buildString {
                        if (state.wifi.standard != "—") append(state.wifi.standard.substringBefore(" ("))
                        state.wifi.channel?.let {
                            if (isNotEmpty()) append(" · ")
                            append("CH $it")
                        }
                    }.ifBlank { "—" })
                    SignalMetricRow("信号强度", state.wifi.rssi, "dBm") { SignalGrades.wifiRssi(it) }
                }

                if (state.link.transport == "蜂窝移动数据") {
                    val profile = state.deviceProfile
                    InfoRow(
                        "运营商",
                        if (profile.show5A) {
                            profile.fiveALabel(state.cellular.operator, state.cellular.simOperator)
                        } else state.cellular.operator,
                    )
                    if (profile.show5A) {
                        Text(
                            text = DeviceProfile.FIVE_A_NOTE,
                            fontSize = 11.sp,
                            color = MaterialTheme.colorScheme.onSurfaceVariant,
                            modifier = Modifier.padding(top = 2.dp),
                        )
                        Text(
                            text = DeviceProfile.API_NOTICE,
                            fontSize = 11.sp,
                            lineHeight = 16.sp,
                            color = MaterialTheme.colorScheme.onSurfaceVariant,
                            modifier = Modifier.padding(top = 4.dp),
                        )
                    } else if (profile.apiRestricted) {
                        Text(
                            text = DeviceProfile.API_NOTICE,
                            fontSize = 11.sp,
                            lineHeight = 16.sp,
                            color = MaterialTheme.colorScheme.onSurfaceVariant,
                            modifier = Modifier.padding(top = 4.dp),
                        )
                    } else {
                        InfoRow("网络制式", state.cellular.displayNetwork)
                        val bands = state.cellular.cells.filter { it.serving }.map { it.band }
                            .ifEmpty { state.cellular.observedBands }
                        InfoRow("网络频段", bands.joinToString(" / ").ifBlank { "—" })
                        SignalMetricRow("RSRP", state.cellular.signal.nrRsrp
                            ?: state.cellular.signal.lteRsrp, "dBm") { SignalGrades.rsrp(it) }
                        SignalMetricRow("RSRQ", state.cellular.signal.nrRsrq
                            ?: state.cellular.signal.lteRsrq, "dB") { SignalGrades.rsrq(it) }
                        SignalMetricRow("SINR", state.cellular.signal.nrSinr
                            ?: state.cellular.signal.lteSinr, "dB") { SignalGrades.sinr(it) }
                    }
                }
            }
        }

        item {
            SectionTitle("测速设置")
            InfoCard {
                Row(
                    modifier = Modifier.fillMaxWidth(),
                    horizontalArrangement = Arrangement.spacedBy(8.dp),
                ) {
                    TabButton("参数", configTab == 0, Modifier.weight(1f)) { configTab = 0 }
                    TabButton("CONF", configTab == 1, Modifier.weight(1f)) { configTab = 1 }
                }

                if (configTab == 0) {
                    Text("测速时长", fontSize = 12.sp, color = MaterialTheme.colorScheme.onSurfaceVariant)
                    ChipRow(
                        options = listOf("不限", "10s", "30s", "60s", "自定义"),
                        selected = when (config.durationSec) {
                            0 -> "不限"
                            10 -> "10s"
                            30 -> "30s"
                            60 -> "60s"
                            else -> "自定义"
                        },
                    ) { label ->
                        val sec = when (label) {
                            "不限" -> 0
                            "10s" -> 10
                            "30s" -> 30
                            "60s" -> 60
                            else -> customSeconds.toIntOrNull() ?: config.durationSec
                        }
                        commit(config.copy(durationSec = sec))
                    }
                    if (config.durationSec !in setOf(0, 10, 30, 60)) {
                        OutlinedTextField(
                            value = customSeconds,
                            onValueChange = { customSeconds = it },
                            label = { Text("自定义秒数") },
                            singleLine = true,
                            modifier = Modifier.fillMaxWidth(),
                        )
                    }

                    Text("流量上限", fontSize = 12.sp, color = MaterialTheme.colorScheme.onSurfaceVariant)
                    ChipRow(
                        options = listOf("不限", "50MB", "100MB", "500MB", "自定义"),
                        selected = when (config.limitMb) {
                            0 -> "不限"
                            50 -> "50MB"
                            100 -> "100MB"
                            500 -> "500MB"
                            else -> "自定义"
                        },
                    ) { label ->
                        val mb = when (label) {
                            "不限" -> 0
                            "50MB" -> 50
                            "100MB" -> 100
                            "500MB" -> 500
                            else -> customMb.toIntOrNull() ?: config.limitMb
                        }
                        commit(config.copy(limitMb = mb))
                    }
                    if (config.limitMb !in setOf(0, 50, 100, 500)) {
                        OutlinedTextField(
                            value = customMb,
                            onValueChange = { customMb = it },
                            label = { Text("自定义 MB") },
                            singleLine = true,
                            modifier = Modifier.fillMaxWidth(),
                        )
                    }

                    Row(
                        modifier = Modifier.fillMaxWidth(),
                        horizontalArrangement = Arrangement.spacedBy(8.dp),
                    ) {
                        Column(Modifier.weight(1f)) {
                            Text("方向", fontSize = 12.sp, color = MaterialTheme.colorScheme.onSurfaceVariant)
                            ChipRow(
                                options = listOf("双向", "下载", "上传"),
                                selected = when (config.mode) {
                                    "download" -> "下载"
                                    "upload" -> "上传"
                                    else -> "双向"
                                },
                            ) { label ->
                                val mode = when (label) {
                                    "下载" -> "download"
                                    "上传" -> "upload"
                                    else -> "both"
                                }
                                commit(config.copy(mode = mode))
                            }
                        }
                        Column(Modifier.weight(1f)) {
                            Text("并发", fontSize = 12.sp, color = MaterialTheme.colorScheme.onSurfaceVariant)
                            ChipRow(
                                options = listOf("1", "2", "4"),
                                selected = config.connections.toString(),
                            ) { label ->
                                commit(config.copy(connections = label.toInt()))
                            }
                        }
                    }

                    TextButton(onClick = { showServer = !showServer }) {
                        Text(if (showServer) "收起测速地址" else "自定义测速地址")
                    }
                    if (showServer) {
                        OutlinedTextField(
                            value = config.downloadUrl,
                            onValueChange = { commit(config.copy(downloadUrl = it)) },
                            label = { Text("下载地址") },
                            singleLine = true,
                            modifier = Modifier.fillMaxWidth(),
                        )
                        OutlinedTextField(
                            value = config.uploadUrl,
                            onValueChange = { commit(config.copy(uploadUrl = it)) },
                            label = { Text("上传地址") },
                            singleLine = true,
                            modifier = Modifier.fillMaxWidth(),
                        )
                    }
                } else {
                    OutlinedTextField(
                        value = confText,
                        onValueChange = { confText = it },
                        label = { Text("CONF 内容") },
                        textStyle = androidx.compose.ui.text.TextStyle(
                            fontFamily = FontFamily.Monospace,
                            fontSize = 12.sp,
                        ),
                        minLines = 9,
                        modifier = Modifier.fillMaxWidth(),
                    )
                    if (confError.isNotBlank()) {
                        Text(confError, fontSize = 12.sp, color = MaterialTheme.colorScheme.error)
                    }
                    Row(
                        modifier = Modifier.fillMaxWidth(),
                        horizontalArrangement = Arrangement.spacedBy(8.dp),
                    ) {
                        OutlinedButton(
                            onClick = { filePicker.launch(arrayOf("*/*")) },
                            modifier = Modifier.weight(1f),
                        ) { Text("导入 .conf") }
                        Button(
                            onClick = {
                                val parsed = onApplyConf(confText)
                                confError = parsed.errors.joinToString("\n")
                            },
                            modifier = Modifier.weight(1f),
                        ) { Text("应用 CONF") }
                    }
                    TextButton(onClick = {
                        confText = SpeedConfig.toConf(SpeedConfig())
                        confError = ""
                        onConfigChange(SpeedConfig())
                    }) { Text("恢复默认配置") }
                }
            }
        }
    }
}

private val DownBlue = Color(0xFF2563EB)

@Composable
private fun TabButton(text: String, selected: Boolean, modifier: Modifier = Modifier, onClick: () -> Unit) {
    val bg = if (selected) MaterialTheme.colorScheme.primary.copy(alpha = 0.14f)
    else MaterialTheme.colorScheme.surfaceContainerHigh
    val fg = if (selected) MaterialTheme.colorScheme.primary
    else MaterialTheme.colorScheme.onSurfaceVariant
    Text(
        text = text,
        fontSize = 13.sp,
        fontWeight = if (selected) FontWeight.SemiBold else FontWeight.Normal,
        color = fg,
        modifier = modifier
            .background(bg, RoundedCornerShape(10.dp))
            .clickable(onClick = onClick)
            .padding(vertical = 8.dp),
        textAlign = TextAlign.Center,
    )
}

@Composable
private fun ChipRow(options: List<String>, selected: String, onSelect: (String) -> Unit) {
    Row(
        modifier = Modifier.fillMaxWidth().horizontalScroll(rememberScrollState()),
        horizontalArrangement = Arrangement.spacedBy(6.dp),
    ) {
        options.forEach { option ->
            FilterChip(
                selected = option == selected,
                onClick = { onSelect(option) },
                label = { Text(option, fontSize = 12.sp) },
            )
        }
    }
}

private fun Float.f1(): String = String.format(Locale.getDefault(), "%.1f", this)
