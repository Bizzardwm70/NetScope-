package com.example.netscope.data

import android.content.Context
import android.os.Build

/**
 * 设备与系统环境识别。
 *
 * 华为 Mate 60 系列及以后的机型在纯血鸿蒙（HarmonyOS NEXT / 5+）上不再向普通应用
 * 开放 NR-ARFCN、RSRP / RSRQ / SINR、小区频段等底层接口；系统状态栏以「5A」
 * 表示 5G 与 4G 智能优选网络。本类用于识别该环境并给出标注与提示。
 */
data class DeviceProfile(
    val model: String = "",
    val device: String = "",
    val osDisplay: String = "",
    val isHuawei: Boolean = false,
    val isHarmonyNext: Boolean = false,
    val isMate60OrLater: Boolean = false,
    val viaDroidBox: Boolean = false,
) {
    /** Mate 60 系列及以后的华为新机：系统不再开放相关底层 API */
    val apiRestricted: Boolean get() = isHuawei && isMate60OrLater

    /** 纯血鸿蒙（原生或卓易通转译安卓版）+ Mate 60 系列及以后：标注「运营商 5A」 */
    val show5A: Boolean get() = isHuawei && isHarmonyNext && isMate60OrLater

    fun fiveALabel(operator: String, simOperator: String): String {
        val op = listOf(operator, simOperator)
            .firstOrNull { it.isNotBlank() && it != "—" }
        return if (op != null) "$op 5A" else "5A 网络"
    }

    companion object {
        const val FIVE_A_NOTE = "5A 是 5G 和 4G 智能优选网络"
        const val API_NOTICE =
            "华为 Mate 60 系列及以后的华为新机系统不再开放相关 API 接口，" +
                "NR-ARFCN、RSRP / RSRQ / SINR、小区频段等底层参数无法读取。"

        private val PRE_60 = listOf(
            "mate 50", "mate50", "mate x3", "p60", "p50", "p40", "p30",
            "nova 11", "nova 10", "nova 9", "pocket s", "enjoy 70",
        )

        private val MATE_60_PLUS = listOf(
            "mate 60", "mate60", "mate 70", "mate70", "mate 80", "mate80",
            "mate 90", "mate90", "mate x5", "mate x6", "mate x7", "mate xt",
            "pura 70", "pura70", "pura 80", "pura80", "pura 90", "pura x",
            "nova 12", "nova 13", "nova 14", "nova 15", "pocket 2",
        )

        // 华为内部型号前缀，Build.MODEL 常见形式如 ALN-AL00 / PLA-AL00
        private val MODEL_PREFIX = Regex(
            "(?:^|[-_ ])(ALN|BRA|ADA|CEA|LNA|PLA|HBN|ALT|NXT|VYG|MNA|GRL|TNA)(?:[-_ ]|$)",
            RegexOption.IGNORE_CASE,
        )

        private val HARMONY_MAJOR = Regex("(?:HarmonyOS|OpenHarmony)\\s+(\\d+)", RegexOption.IGNORE_CASE)

        fun detect(context: Context): DeviceProfile {
            val model = Build.MODEL.orEmpty()
            val device = Build.DEVICE.orEmpty()
            val display = Build.DISPLAY.orEmpty()
            val manufacturer = listOf(Build.MANUFACTURER, Build.BRAND).joinToString(" ")
            val fingerprint = Build.FINGERPRINT.orEmpty()

            val isHuawei = containsAny(manufacturer, "huawei", "harmony") ||
                containsAny(display, "harmonyos") ||
                containsAny(fingerprint, "huawei")

            val harmonyProp = systemProperty("ro.harmonyos.version") +
                systemProperty("ro.build.version.harmonyos")
            val nextProp = systemProperty("ro.harmonyos.next")
            val majorFromDisplay = HARMONY_MAJOR.find(display)?.groupValues?.getOrNull(1)?.toIntOrNull()
            val majorFromProp = HARMONY_MAJOR.find(harmonyProp)?.groupValues?.getOrNull(1)?.toIntOrNull()
                ?: harmonyProp.trim().takeWhile { it.isDigit() }.toIntOrNull()

            val viaDroidBox = isHuawei && (
                systemProperty("ro.droidbox.version").isNotBlank() ||
                    systemProperty("ro.droidbox.sdk").isNotBlank() ||
                    containsAny(fingerprint, "droidbox", "ark", "harmonyos next") ||
                    hasPackage(context, "com.huawei.droidbox", "com.droidbox.bridge")
                )

            val isHarmonyNext = isHuawei && (
                display.contains("NEXT", ignoreCase = true) ||
                    nextProp.equals("true", ignoreCase = true) ||
                    nextProp == "1" ||
                    (majorFromDisplay != null && majorFromDisplay >= 5) ||
                    (majorFromProp != null && majorFromProp >= 5) ||
                    viaDroidBox
                )

            val combined = "$model $device".lowercase()
            val isPre60 = PRE_60.any { combined.contains(it) }
            val isMate60OrLater = isHuawei && !isPre60 && (
                MATE_60_PLUS.any { combined.contains(it) } ||
                    MODEL_PREFIX.containsMatchIn("$model $device") ||
                    // 纯血鸿蒙正式适配自 Mate 60 系列起，排除已知老机型后视为 Mate 60 及以后
                    (isHarmonyNext && combined.isNotBlank())
                )

            return DeviceProfile(
                model = model,
                device = device,
                osDisplay = display,
                isHuawei = isHuawei,
                isHarmonyNext = isHarmonyNext,
                isMate60OrLater = isMate60OrLater,
                viaDroidBox = viaDroidBox,
            )
        }

        private fun containsAny(text: String, vararg keywords: String): Boolean {
            val lower = text.lowercase()
            return keywords.any { lower.contains(it) }
        }

        private fun systemProperty(key: String): String = runCatching {
            Class.forName("android.os.SystemProperties")
                .getMethod("get", String::class.java)
                .invoke(null, key) as? String
        }.getOrNull().orEmpty()

        private fun hasPackage(context: Context, vararg names: String): Boolean {
            val pm = context.packageManager
            return names.any { name ->
                runCatching { pm.getPackageInfo(name, 0) }.isSuccess
            }
        }
    }
}
