import Foundation

/// 基于 URLSession 的真实 HTTP 流式测速器，无限制模式持续往返直到手动停止
@MainActor
final class SpeedTester: NSObject, URLSessionDataDelegate {
    private let config: SpeedConfig
    private let onState: (SpeedResult) -> Void
    private let onSample: (Double, Double) -> Void
    private var session: URLSession!
    private var stopped = false
    private var downBytes: Int64 = 0
    private var upBytes: Int64 = 0
    private var startedAt = Date()
    private var lastDown: Int64 = 0
    private var lastUp: Int64 = 0
    private var lastTick = Date()
    private var phase: SpeedPhase = .idle
    private var ticker: Timer?
    private var currentTask: URLSessionTask?
    private var continuation: CheckedContinuation<Void, Error>?

    init(
        config: SpeedConfig,
        onState: @escaping (SpeedResult) -> Void,
        onSample: @escaping (Double, Double) -> Void
    ) {
        self.config = config
        self.onState = onState
        self.onSample = onSample
        super.init()
        session = URLSession(configuration: .default, delegate: self, delegateQueue: nil)
    }

    func start() {
        stopped = false
        startedAt = Date()
        lastTick = startedAt
        ticker = Timer.scheduledTimer(withTimeInterval: 0.25, repeats: true) { [weak self] _ in
            Task { @MainActor in self?.tick() }
        }
        Task { @MainActor in await run() }
    }

    func stop() {
        guard !stopped else { return }
        stopped = true
        currentTask?.cancel()
        continuation?.resume()
        continuation = nil
        session.invalidateAndCancel()
        finish(.stopped, "")
    }

    private func tick() {
        let now = Date()
        let seconds = max(now.timeIntervalSince(lastTick), 0.01)
        let down = max(Double(downBytes - lastDown) * 8 / seconds / 1_000_000, 0)
        let up = max(Double(upBytes - lastUp) * 8 / seconds / 1_000_000, 0)
        lastDown = downBytes
        lastUp = upBytes
        lastTick = now
        onSample(down, up)
        emit(down, up)
    }

    private func limitReached() -> Bool {
        config.limitMb > 0 && (downBytes + upBytes) >= config.limitBytes
    }

    private func durationReached() -> Bool {
        config.durationSec > 0 && Date().timeIntervalSince(startedAt) >= Double(config.durationSec)
    }

    private func shouldContinue() -> Bool {
        !stopped && !limitReached() && !durationReached()
    }

    private func run() async {
        var failure = ""
        do {
            if config.mode != "upload" {
                phase = .download
                try await runDownload()
            }
            if shouldContinue() && config.mode != "download" {
                phase = .upload
                try await runUpload()
            }
        } catch {
            if !stopped { failure = error.localizedDescription }
        }
        finish(stopped ? .stopped : (failure.isEmpty ? .finished : .error), failure)
    }

    private func runDownload() async throws {
        while shouldContinue() {
            guard let url = URL(string: config.downloadUrl) else {
                throw NSError(domain: "NetScope", code: 1, userInfo: [NSLocalizedDescriptionKey: "下载地址无效"])
            }
            var request = URLRequest(url: url)
            request.setValue("identity", forHTTPHeaderField: "Accept-Encoding")
            request.setValue("NetScope/1.2", forHTTPHeaderField: "User-Agent")
            try await withCheckedThrowingContinuation { (cont: CheckedContinuation<Void, Error>) in
                continuation = cont
                let task = session.dataTask(with: request)
                currentTask = task
                task.resume()
            }
        }
    }

    private func runUpload() async throws {
        let chunk = Data(count: 262144)
        while shouldContinue() {
            guard let url = URL(string: config.uploadUrl) else {
                throw NSError(domain: "NetScope", code: 2, userInfo: [NSLocalizedDescriptionKey: "上传地址无效"])
            }
            var request = URLRequest(url: url)
            request.httpMethod = "POST"
            request.setValue("application/octet-stream", forHTTPHeaderField: "Content-Type")
            request.setValue("NetScope/1.2", forHTTPHeaderField: "User-Agent")
            let (_, response) = try await session.upload(for: request, from: chunk)
            if let http = response as? HTTPURLResponse, !(200...399).contains(http.statusCode) {
                throw NSError(domain: "NetScope", code: http.statusCode,
                              userInfo: [NSLocalizedDescriptionKey: "HTTP \(http.statusCode)"])
            }
            upBytes += Int64(chunk.count)
        }
    }

    nonisolated func urlSession(_ session: URLSession, dataTask: URLSessionDataTask, didReceive data: Data) {
        Task { @MainActor in
            downBytes += Int64(data.count)
            if !shouldContinue() {
                currentTask?.cancel()
                continuation?.resume()
                continuation = nil
            }
        }
    }

    nonisolated func urlSession(_ session: URLSession, task: URLSessionTask, didCompleteWithError error: Error?) {
        Task { @MainActor in
            let cont = continuation
            continuation = nil
            currentTask = nil
            if let error, !stopped {
                cont?.resume(throwing: error)
            } else {
                cont?.resume()
            }
        }
    }

    private func emit(_ down: Double, _ up: Double) {
        var result = SpeedResult()
        result.phase = phase
        result.downMbps = down
        result.upMbps = up
        result.downBytes = downBytes
        result.upBytes = upBytes
        result.elapsedSec = Date().timeIntervalSince(startedAt)
        onState(result)
    }

    private func finish(_ phase: SpeedPhase, _ error: String) {
        ticker?.invalidate()
        ticker = nil
        var result = SpeedResult()
        result.phase = phase
        result.downBytes = downBytes
        result.upBytes = upBytes
        result.elapsedSec = Date().timeIntervalSince(startedAt)
        result.error = error
        onState(result)
    }
}
