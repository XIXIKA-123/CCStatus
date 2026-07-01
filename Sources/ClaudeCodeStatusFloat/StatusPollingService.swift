import ClaudeCodeStatusCore
import Foundation

final class StatusPollingService: @unchecked Sendable {
    typealias SnapshotHandler = (SessionSnapshot) -> Void

    private let queue = DispatchQueue(label: "ClaudeCodeStatusFloat.status-polling", qos: .utility)
    private let processMonitor: ProcessMonitor
    private let windowInspector: AccessibilityWindowInspector
    private let sessionFileProbe: SessionFileProbe
    private let transcriptReader: TranscriptReader
    private let engine: ActivityHeuristicEngine
    private let store: SessionStore

    private var timer: DispatchSourceTimer?
    private var snapshotHandler: SnapshotHandler?

    init(
        processMonitor: ProcessMonitor = ProcessMonitor(),
        windowInspector: AccessibilityWindowInspector = AccessibilityWindowInspector(),
        sessionFileProbe: SessionFileProbe = SessionFileProbe(),
        transcriptReader: TranscriptReader = TranscriptReader(),
        engine: ActivityHeuristicEngine = ActivityHeuristicEngine(),
        store: SessionStore = SessionStore()
    ) {
        self.processMonitor = processMonitor
        self.windowInspector = windowInspector
        self.sessionFileProbe = sessionFileProbe
        self.transcriptReader = transcriptReader
        self.engine = engine
        self.store = store
    }

    func start(onSnapshot: @escaping SnapshotHandler) {
        snapshotHandler = onSnapshot

        let source = DispatchSource.makeTimerSource(queue: queue)
        source.schedule(deadline: .now(), repeating: .seconds(1), leeway: .milliseconds(100))
        source.setEventHandler { [weak self] in
            self?.poll()
        }
        timer = source
        source.resume()
    }

    func stop() {
        timer?.cancel()
        timer = nil
        snapshotHandler = nil
    }

    func pollNow() {
        queue.async { [weak self] in
            self?.poll()
        }
    }

    private func poll() {
        let processResult = processMonitor.probe()
        let windowResult: WindowProbeResult

        if processResult.hasClaudeProcess {
            windowResult = windowInspector.probeWindows()
        } else {
            windowResult = WindowProbeResult(
                authorized: windowInspector.isAuthorized,
                windows: [],
                errorSummary: nil
            )
        }

        var sessionFileResult: SessionFileProbeResult?
        var transcriptResult: TranscriptProbeResult?

        if let firstPid = processResult.pids.first {
            sessionFileResult = sessionFileProbe.probe(pid: firstPid)

            if sessionFileResult?.status == nil {
                transcriptResult = readTranscript(for: firstPid)
            }
        }

        let observation = SessionObservation(
            process: processResult,
            windows: windowResult,
            now: Date(),
            sessionFile: sessionFileResult,
            transcript: transcriptResult
        )
        let next = engine.evaluate(observation: observation, previous: store.snapshot)
        store.apply(next)

        let snapshot = store.snapshot
        DispatchQueue.main.async { [weak self] in
            self?.snapshotHandler?(snapshot)
        }
    }

    private func readTranscript(for pid: pid_t) -> TranscriptProbeResult? {
        let homeDir = NSHomeDirectory()
        let sessionPath = "\(homeDir)/.claude/sessions/\(pid).json"
        guard let data = FileManager.default.contents(atPath: sessionPath) else {
            return nil
        }
        guard let content = String(data: data, encoding: .utf8) else {
            return nil
        }
        guard let jsonData = content.data(using: .utf8) else {
            return nil
        }
        do {
            guard let json = try JSONSerialization.jsonObject(with: jsonData) as? [String: Any] else {
                return nil
            }
            guard let sessionId = json["sessionId"] as? String else {
                return nil
            }
            let cwd = json["cwd"] as? String ?? homeDir
            return transcriptReader.probe(sessionId: sessionId, cwd: cwd)
        } catch {
            return nil
        }
    }
}
