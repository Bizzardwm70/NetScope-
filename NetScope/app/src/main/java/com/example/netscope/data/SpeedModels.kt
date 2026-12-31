package com.example.netscope.data

/** 连接类型与 IP 信息，用于测速时标注网络路径 */
data class LinkInfo(
    val transport: String = "—",
    val detail: String = "—",
    val ipv4: List<String> = emptyList(),
    val ipv6: List<String> = emptyList(),
    val interfaceName: String? = null,
)

/** 测速配置：0 表示无限制 */
data class SpeedConfig(
    val durationSec: Int = 0,
    val limitMb: Int = 0,
    val mode: String = "both",
    val connections: Int = 1,
    val downloadUrl: String = DEFAULT_DOWNLOAD_URL,
    val uploadUrl: String = DEFAULT_UPLOAD_URL,
    val errors: List<String> = emptyList(),
) {
    val unlimited: Boolean get() = durationSec <= 0 && limitMb <= 0
    val limitBytes: Long get() = limitMb.toLong() * 1024L * 1024L

    companion object {
        const val DEFAULT_DOWNLOAD_URL = "https://speed.cloudflare.com/__down?bytes=100000000"
        const val DEFAULT_UPLOAD_URL = "https://speed.cloudflare.com/__up"

        fun toConf(config: SpeedConfig): String = buildString {
            appendLine("# NetScope 测速配置")
            appendLine("# seconds=0 / limit_mb=0 表示无限制")
            appendLine("seconds=${config.durationSec}")
            appendLine("limit_mb=${config.limitMb}")
            appendLine("mode=${config.mode}")
            appendLine("connections=${config.connections}")
            appendLine("download_url=${config.downloadUrl}")
            appendLine("upload_url=${config.uploadUrl}")
        }

        fun parse(text: String): SpeedConfig {
            val values = LinkedHashMap<String, String>()
            val errors = ArrayList<String>()
            text.lineSequence().forEachIndexed { index, raw ->
                val line = raw.substringBefore('#').substringBefore(';').trim()
                if (line.isEmpty() || line.startsWith("[")) return@forEachIndexed
                val pos = line.indexOfFirst { it == '=' || it == ':' }
                if (pos < 0) {
                    errors.add("第 ${index + 1} 行格式错误：$line")
                    return@forEachIndexed
                }
                val key = line.substring(0, pos).trim().lowercase()
                    .replace(Regex("[\\s_-]"), "")
                val value = line.substring(pos + 1).trim().trim('"', '\'')
                values[key] = value
            }

            fun intOf(vararg keys: String): Int? {
                for (key in keys) {
                    val raw = values[key] ?: continue
                    val n = raw.toIntOrNull()
                        ?: run { errors.add("$key 需要整数：$raw"); return null }
                    if (n < 0) errors.add("$key 不能为负数")
                    return n.coerceAtLeast(0)
                }
                return null
            }

            var duration = intOf("seconds", "duration", "durationsec", "time", "testseconds", "testtime") ?: 0
            var limitMb = intOf("limitmb", "datalimitmb", "maxmb", "trafficlimitmb", "mb", "trafficlimit") ?: 0
            val unlimited = values["unlimited"]?.lowercase() in setOf("true", "1", "yes", "on")
            if (unlimited) {
                duration = 0
                limitMb = 0
            }
            if (duration > 600) {
                errors.add("测速时长上限 600 秒")
                duration = 600
            }
            if (limitMb > 100000) {
                errors.add("流量上限 100000 MB")
                limitMb = 100000
            }

            val mode = (values["mode"] ?: values["testmode"] ?: "both").lowercase()
            if (mode !in setOf("download", "upload", "both")) {
                errors.add("mode 应为 download / upload / both")
            }
            val connections = intOf("connections", "threads", "concurrency") ?: 1
            if (connections !in 1..4) {
                errors.add("connections 范围 1~4")
            }

            val server = values["server"]
            var download = values["downloadurl"] ?: values["downurl"]
                ?: (values["url"] ?: server)?.let { it.trimEnd('/') + "/__down?bytes=100000000" }
                ?: DEFAULT_DOWNLOAD_URL
            var upload = values["uploadurl"] ?: values["upurl"]
                ?: (values["url"] ?: server)?.let { it.trimEnd('/') + "/__up" }
                ?: DEFAULT_UPLOAD_URL
            if (server != null && values["url"] != null) {
                download = values["downloadurl"] ?: values["downurl"] ?: download
                upload = values["uploadurl"] ?: values["upurl"] ?: upload
            }
            if (!download.startsWith("http://") && !download.startsWith("https://")) {
                errors.add("download_url 需以 http(s):// 开头")
                download = DEFAULT_DOWNLOAD_URL
            }
            if (!upload.startsWith("http://") && !upload.startsWith("https://")) {
                errors.add("upload_url 需以 http(s):// 开头")
                upload = DEFAULT_UPLOAD_URL
            }

            return SpeedConfig(
                durationSec = duration,
                limitMb = limitMb,
                mode = if (mode in setOf("download", "upload", "both")) mode else "both",
                connections = connections.coerceIn(1, 4),
                downloadUrl = download,
                uploadUrl = upload,
                errors = errors,
            )
        }
    }
}

enum class SpeedPhase { IDLE, DOWNLOAD, UPLOAD, FINISHED, STOPPED, ERROR }

data class SpeedResult(
    val phase: SpeedPhase = SpeedPhase.IDLE,
    val downMbps: Float = 0f,
    val upMbps: Float = 0f,
    val downBytes: Long = 0L,
    val upBytes: Long = 0L,
    val elapsedSec: Float = 0f,
    val error: String? = null,
)

/** 30 秒速率趋势中的一个采样点 */
data class TrendPoint(
    val downMbps: Float,
    val upMbps: Float,
    val timestamp: Long = System.currentTimeMillis(),
)
