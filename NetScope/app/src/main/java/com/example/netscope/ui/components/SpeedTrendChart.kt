package com.example.netscope.ui.components

import androidx.compose.foundation.Canvas
import androidx.compose.foundation.background
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.Path
import androidx.compose.ui.graphics.StrokeCap
import androidx.compose.ui.graphics.StrokeJoin
import androidx.compose.ui.graphics.drawscope.Stroke
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import com.example.netscope.data.TrendPoint
import java.util.Locale

private val DownColor = Color(0xFF2563EB)
private val UpColor = Color(0xFF0D9488)

@Composable
fun SpeedTrendChart(points: List<TrendPoint>, modifier: Modifier = Modifier) {
    val peak = (points.maxOfOrNull { maxOf(it.downMbps, it.upMbps) } ?: 0f)
        .coerceAtLeast(10f) * 1.15f
    val grid = MaterialTheme.colorScheme.outlineVariant
    val labelColor = MaterialTheme.colorScheme.onSurfaceVariant
    val chartHeight = 148.dp

    Column(modifier = modifier.fillMaxWidth()) {
        Row(
            modifier = Modifier.fillMaxWidth().padding(bottom = 6.dp),
            horizontalArrangement = Arrangement.SpaceBetween,
            verticalAlignment = Alignment.CenterVertically,
        ) {
            Text("近 30 秒趋势", fontSize = 13.sp, fontWeight = FontWeight.Medium)
            Row(horizontalArrangement = Arrangement.spacedBy(12.dp)) {
                LegendDot(DownColor, "下行")
                LegendDot(UpColor, "上行")
            }
        }
        Canvas(modifier = Modifier.fillMaxWidth().height(chartHeight)) {
            val w = size.width
            val h = size.height - 18.dp.toPx()
            for (i in 0..3) {
                val y = h * i / 3f
                drawLine(grid, Offset(0f, y), Offset(w, y), strokeWidth = 1f)
            }
            if (points.isEmpty()) return@Canvas

            val step = w / 29f
            val startX = w - (points.size - 1) * step
            fun yOf(value: Float): Float = h - (value / peak).coerceIn(0f, 1f) * h
            fun buildPath(selector: (TrendPoint) -> Float): Path {
                val path = Path()
                points.forEachIndexed { idx, point ->
                    val x = startX + idx * step
                    val y = yOf(selector(point))
                    if (idx == 0) path.moveTo(x, y) else path.lineTo(x, y)
                }
                return path
            }

            val downPath = buildPath { it.downMbps }
            val fill = Path().apply {
                addPath(downPath)
                lineTo(startX + (points.size - 1) * step, h)
                lineTo(startX, h)
                close()
            }
            drawPath(fill, DownColor.copy(alpha = 0.12f))
            drawPath(
                downPath, DownColor,
                style = Stroke(width = 2.5.dp.toPx(), cap = StrokeCap.Round, join = StrokeJoin.Round),
            )
            drawPath(
                buildPath { it.upMbps }, UpColor,
                style = Stroke(width = 2.dp.toPx(), cap = StrokeCap.Round, join = StrokeJoin.Round),
            )
        }
        Row(
            modifier = Modifier.fillMaxWidth(),
            horizontalArrangement = Arrangement.SpaceBetween,
        ) {
            Text("-30s", fontSize = 10.sp, color = labelColor)
            Text(
                "峰值 ${String.format(Locale.getDefault(), "%.1f", peak)} Mbps",
                fontSize = 10.sp,
                color = labelColor,
            )
            Text("现在", fontSize = 10.sp, color = labelColor)
        }
    }
}

@Composable
private fun LegendDot(color: Color, label: String) {
    Row(verticalAlignment = Alignment.CenterVertically) {
        Box(
            modifier = Modifier
                .size(8.dp)
                .background(color, RoundedCornerShape(50)),
        )
        Text(
            text = label,
            fontSize = 11.sp,
            color = MaterialTheme.colorScheme.onSurfaceVariant,
            modifier = Modifier.padding(start = 4.dp),
        )
    }
}
