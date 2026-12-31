package com.example.netscope.data

import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.SupervisorJob
import kotlinx.coroutines.async
import kotlinx.coroutines.awaitAll
import kotlinx.coroutines.cancel
import kotlinx.coroutines.delay
import kotlinx.coroutines.isActive
import kotlinx.coroutines.launch
import kotlinx.coroutines.withContext
import java.io.IOException
import java.net.HttpURLConnection
import java.net.URL
import java.util.concurrent.CopyOnWriteArrayList
import java.util.concurrent.atomic.AtomicLong

/** 基于真实 HTTP 流的测速器；无限制模式会持续往返直到手动停止 */
class SpeedTester(
    private val config: SpeedConfig,
    private val onState: (SpeedResult) -> Unit,
) {
    private val scope = CoroutineScope(Dispatchers.IO + SupervisorJob())
    private val activeConnections = CopyOnWriteArrayList<HttpURLConnection>()
    private val downBytes = AtomicLong()
    private val upBytes = AtomicLong()

    @Volatile private var stopped = false
    @Volatile private var phase = SpeedPhase.IDLE
    private var startedNanos = 0L

    fun start() {
        startedNanos = System.nanoTime()
        scope.launch {
            var lastDown = 0L
            var lastUp = 0L
            var lastTick = System.nanoTime()
            val ticker = launch {
                while (isActive && !stopped) {
                    delay(250L)
                    val now = System.nanoTime()
                    val seconds = ((now - lastTick) / 1_000_000_000f).coerceAtLeast(0.01f)
                    val d = downBytes.get()
                    val u = upBytes.get()
                    val downMbps = ((d - lastDown) * 8f / seconds / 1_000_000f).coerceAtLeast(0f)
                    val upMbps = ((u - lastUp) * 8f / seconds / 1_000_000f).coerceAtLeast(0f)
                    lastDown = d
                    lastUp = u
                    lastTick = now
                    onState(
                        SpeedResult(
                            phase = phase,
                            downMbps = downMbps,
                            upMbps = upMbps,
                            downBytes = d,
                            upBytes = u,
                            elapsedSec = (now - startedNanos) / 1_000_000_000f,
                        )
                    )
                }
            }

            var failure: String? = null
            try {
                if (config.mode != "upload") {
                    phase = SpeedPhase.DOWNLOAD
                    runDownload()
                }
                if (!stopped && failure == null && config.mode != "download") {
                    phase = SpeedPhase.UPLOAD
                    runUpload()
                }
            } catch (e: Exception) {
                if (!stopped) failure = e.message ?: e.javaClass.simpleName
            } finally {
                ticker.cancel()
                val now = System.nanoTime()
                val ended = when {
                    failure != null -> SpeedPhase.ERROR
                    stopped && !limitReached() && !durationReached() -> SpeedPhase.STOPPED
                    else -> SpeedPhase.FINISHED
                }
                phase = ended
                activeConnections.forEach { runCatching { it.disconnect() } }
                activeConnections.clear()
                onState(
                    SpeedResult(
                        phase = ended,
                        downMbps = 0f,
                        upMbps = 0f,
                        downBytes = downBytes.get(),
                        upBytes = upBytes.get(),
                        elapsedSec = (now - startedNanos) / 1_000_000_000f,
                        error = failure,
                    )
                )
                scope.cancel()
            }
        }
    }

    fun stop() {
        if (stopped) return
        stopped = true
        activeConnections.forEach { runCatching { it.disconnect() } }
    }

    private fun limitReached(): Boolean =
        config.limitMb > 0 && (downBytes.get() + upBytes.get()) >= config.limitBytes

    private fun durationReached(): Boolean =
        config.durationSec > 0 &&
            (System.nanoTime() - startedNanos) / 1_000_000_000f >= config.durationSec

    private fun shouldContinue(): Boolean = !stopped && !limitReached() && !durationReached()

    private suspend fun runDownload() = withContext(Dispatchers.IO) {
        val buffer = ByteArray(16384)
        val workers = (0 until config.connections).map {
            async {
                while (shouldContinue()) {
                    var conn: HttpURLConnection? = null
                    try {
                        conn = (URL(config.downloadUrl).openConnection() as HttpURLConnection).apply {
                            connectTimeout = 10_000
                            readTimeout = 10_000
                            instanceFollowRedirects = true
                            setRequestProperty("Accept-Encoding", "identity")
                            setRequestProperty("User-Agent", "NetScope/1.2")
                        }
                        activeConnections.add(conn!!)
                        conn.connect()
                        if (conn.responseCode !in 200..399) {
                            throw IOException("HTTP ${conn.responseCode}")
                        }
                        conn.inputStream.use { input ->
                            while (shouldContinue()) {
                                val read = input.read(buffer)
                                if (read < 0) break
                                downBytes.addAndGet(read.toLong())
                            }
                        }
                    } catch (e: Exception) {
                        if (!stopped) throw e
                    } finally {
                        conn?.disconnect()
                        activeConnections.remove(conn)
                    }
                }
            }
        }
        workers.awaitAll()
    }

    private suspend fun runUpload() = withContext(Dispatchers.IO) {
        val chunk = ByteArray(65536) { 0 }
        val workers = (0 until config.connections).map {
            async {
                while (shouldContinue()) {
                    var conn: HttpURLConnection? = null
                    try {
                        conn = (URL(config.uploadUrl).openConnection() as HttpURLConnection).apply {
                            requestMethod = "POST"
                            connectTimeout = 10_000
                            readTimeout = 15_000
                            doOutput = true
                            setChunkedStreamingMode(65536)
                            setRequestProperty("Content-Type", "application/octet-stream")
                            setRequestProperty("User-Agent", "NetScope/1.2")
                        }
                        activeConnections.add(conn!!)
                        conn.connect()
                        conn.outputStream.use { out ->
                            while (shouldContinue()) {
                                out.write(chunk)
                                upBytes.addAndGet(chunk.size.toLong())
                            }
                            out.flush()
                        }
                        if (!stopped && conn.responseCode !in 200..399) {
                            throw IOException("HTTP ${conn.responseCode}")
                        }
                    } catch (e: Exception) {
                        if (!stopped) throw e
                    } finally {
                        conn?.disconnect()
                        activeConnections.remove(conn)
                    }
                }
            }
        }
        workers.awaitAll()
    }
}
