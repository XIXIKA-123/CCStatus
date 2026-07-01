import ClaudeCodeStatusCore
import Foundation

@main
struct CoreChecks {
    static func main() {
        var checks = CheckSuite()
        checks.run("returns offline when Claude Code has been absent for at least ten seconds", returnsOfflineAfterAbsenceThreshold)
        checks.run("detects waiting state from approval and permission words in window titles", detectsWaitingWords)
        checks.run("detects stale when process remains but observable details do not change for ten minutes", detectsStaleAfterTenMinutesWithoutChange)
        checks.run("reports active process-only state when accessibility is missing while Claude Code is present", reportsActiveWithoutAccessibility)
        checks.run("reports unknown when process probing times out", reportsUnknownForProcessTimeout)
        checks.run("returns offline immediately on first observation when Claude Code is absent", returnsOfflineImmediatelyOnFirstObservation)
        checks.run("matches bare claude CLI process rows", matchesBareClaudeProcessRows)
        checks.run("preserves status start time while status remains unchanged", preservesStatusStartTimeForSameStatus)
        checks.run("resets status start time when status changes", resetsStatusStartTimeWhenStatusChanges)
        checks.run("detects claude.exe executable name", testClaudeExeExecutableName)
        checks.run("detects direct binary path with anthropic-ai/claude-code", testDirectBinaryPath)
        checks.run("detects npx @anthropic-ai/claude-code invocation", testNpxInvocation)
        checks.run("detects VSCode extension spawned claude.exe process", testVSCodeExtensionSpawnedProcess)
        checks.run("rejects unrelated binary names", testNoFalsePositiveOnRelatedBinaries)
        checks.run("detects busy status from session file", testSessionFileBusyStatus)
        checks.run("detects idle status from session file", testSessionFileIdleStatus)
        checks.run("detects waiting status from session file", testSessionFileWaitingStatus)
        checks.run("returns nil status when session file has no status field", testSessionFileMissingStatus)
        checks.run("returns error when session file not found", testSessionFileNotFound)
        checks.run("returns error for malformed session file JSON", testSessionFileMalformedJSON)
        checks.run("returns last assistant entry type from transcript", testTranscriptLastAssistant)
        checks.run("returns last user entry type from transcript", testTranscriptLastUser)
        checks.run("returns last thinking entry type from transcript", testTranscriptLastThinking)
        checks.run("skips malformed lines in transcript", testTranscriptMalformedLine)
        checks.run("returns nil entry type for empty transcript", testTranscriptEmptyFile)
        checks.run("ignores UI-state events in transcript", testTranscriptIgnoresUIState)
        checks.finish()
    }

    private static func returnsOfflineAfterAbsenceThreshold() throws {
        let now = Date(timeIntervalSinceReferenceDate: 1_000)
        let engine = ActivityHeuristicEngine()
        let previous = SessionSnapshot(
            status: .active,
            projectName: "Demo",
            summary: "Claude Code active",
            statusStartedAt: now.addingTimeInterval(-60),
            lastObservedAt: now.addingTimeInterval(-20),
            confidence: 0.8
        )

        let snapshot = engine.evaluate(
            observation: SessionObservation(
                process: ProcessProbeResult(
                    hasClaudeProcess: false,
                    matchedRows: [],
                    errorSummary: nil,
                    timedOut: false
                ),
                windows: WindowProbeResult(
                    authorized: true,
                    windows: [],
                    errorSummary: nil
                ),
                now: now
            ),
            previous: previous
        )

        try expect(snapshot.status == .offline, "expected offline, got \(snapshot.status)")
        try expect(snapshot.summary == "Claude Code is not running", "unexpected summary: \(snapshot.summary)")
        try expect(snapshot.projectName == nil, "expected no project")
    }

    private static func detectsWaitingWords() throws {
        let now = Date(timeIntervalSinceReferenceDate: 2_000)
        let engine = ActivityHeuristicEngine()

        let snapshot = engine.evaluate(
            observation: SessionObservation(
                process: ProcessProbeResult(
                    hasClaudeProcess: true,
                    matchedRows: ["13719 claude           claude"],
                    errorSummary: nil,
                    timedOut: false
                ),
                windows: WindowProbeResult(
                    authorized: true,
                    windows: [
                        ObservedWindow(
                            appName: "Terminal",
                            title: "Claude Code - approval required for npm install - Demo"
                        )
                    ],
                    errorSummary: nil
                ),
                now: now
            ),
            previous: nil
        )

        try expect(snapshot.status == .waiting, "expected waiting, got \(snapshot.status)")
        try expect(snapshot.projectName == "Demo", "unexpected project: \(snapshot.projectName ?? "nil")")
        try expect(snapshot.summary == "Waiting for user input or approval", "unexpected summary: \(snapshot.summary)")
        try expect(snapshot.confidence > 0.7, "expected confidence > 0.7")
    }

    private static func detectsStaleAfterTenMinutesWithoutChange() throws {
        let now = Date(timeIntervalSinceReferenceDate: 3_000)
        let engine = ActivityHeuristicEngine()
        let previous = SessionSnapshot(
            status: .running,
            projectName: "Demo",
            summary: "Running command",
            statusStartedAt: now.addingTimeInterval(-610),
            lastObservedAt: now.addingTimeInterval(-610),
            confidence: 0.85,
            fingerprint: "Terminal|Claude Code - running tests - Demo"
        )

        let snapshot = engine.evaluate(
            observation: SessionObservation(
                process: ProcessProbeResult(
                    hasClaudeProcess: true,
                    matchedRows: ["13719 claude           claude"],
                    errorSummary: nil,
                    timedOut: false
                ),
                windows: WindowProbeResult(
                    authorized: true,
                    windows: [
                        ObservedWindow(
                            appName: "Terminal",
                            title: "Claude Code - running tests - Demo"
                        )
                    ],
                    errorSummary: nil
                ),
                now: now
            ),
            previous: previous
        )

        try expect(snapshot.status == .stale, "expected stale, got \(snapshot.status)")
        try expect(snapshot.summary == "No observable change for more than 10 minutes", "unexpected summary: \(snapshot.summary)")
        try expect(snapshot.statusStartedAt == previous.statusStartedAt, "expected stale to preserve previous start")
    }

    private static func reportsActiveWithoutAccessibility() throws {
        let now = Date(timeIntervalSinceReferenceDate: 4_000)
        let engine = ActivityHeuristicEngine()

        let snapshot = engine.evaluate(
            observation: SessionObservation(
                process: ProcessProbeResult(
                    hasClaudeProcess: true,
                    matchedRows: ["13719 claude           claude"],
                    errorSummary: nil,
                    timedOut: false
                ),
                windows: WindowProbeResult(
                    authorized: false,
                    windows: [],
                    errorSummary: nil
                ),
                now: now
            ),
            previous: nil
        )

        try expect(snapshot.status == .active, "expected active, got \(snapshot.status)")
        try expect(snapshot.summary == "Claude process detected; grant Accessibility for project and window status", "unexpected summary: \(snapshot.summary)")
    }

    private static func reportsUnknownForProcessTimeout() throws {
        let now = Date(timeIntervalSinceReferenceDate: 4_050)
        let engine = ActivityHeuristicEngine()

        let snapshot = engine.evaluate(
            observation: SessionObservation(
                process: ProcessProbeResult(
                    hasClaudeProcess: false,
                    matchedRows: [],
                    errorSummary: "Process scan timed out",
                    timedOut: true
                ),
                windows: WindowProbeResult(
                    authorized: false,
                    windows: [],
                    errorSummary: nil
                ),
                now: now
            ),
            previous: nil
        )

        try expect(snapshot.status == .unknown, "expected unknown, got \(snapshot.status)")
        try expect(snapshot.summary == "Process scan timed out", "unexpected summary: \(snapshot.summary)")
    }

    private static func returnsOfflineImmediatelyOnFirstObservation() throws {
        let now = Date(timeIntervalSinceReferenceDate: 4_100)
        let engine = ActivityHeuristicEngine()

        let snapshot = engine.evaluate(
            observation: SessionObservation(
                process: ProcessProbeResult(
                    hasClaudeProcess: false,
                    matchedRows: [],
                    errorSummary: nil,
                    timedOut: false
                ),
                windows: WindowProbeResult(
                    authorized: true,
                    windows: [],
                    errorSummary: nil
                ),
                now: now
            ),
            previous: .initialUnknown(now: now)
        )

        try expect(snapshot.status == .offline, "expected offline, got \(snapshot.status)")
        try expect(snapshot.summary == "Claude Code is not running", "unexpected summary: \(snapshot.summary)")
    }

    private static func matchesBareClaudeProcessRows() throws {
        let monitor = ProcessMonitor(processRows: {
            [
                "13719 claude           claude",
                "13720 /bin/zsh         /bin/zsh -l"
            ]
        })

        let result = monitor.probe()
        try expect(result.hasClaudeProcess, "expected bare claude process to match")
        try expect(result.matchedRows.count == 1, "expected one matched row")
    }

    private static func testClaudeExeExecutableName() throws {
        let monitor = ProcessMonitor(processRows: {
            [
                "12345 claude.exe /opt/homebrew/bin/claude"
            ]
        })

        let result = monitor.probe()
        try expect(result.hasClaudeProcess, "expected claude.exe to match")
        try expect(result.matchedRows.count == 1, "expected one matched row")
    }

    private static func testDirectBinaryPath() throws {
        let monitor = ProcessMonitor(processRows: {
            [
                "12345 claude.exe /opt/homebrew/lib/node_modules/@anthropic-ai/claude-code/bin/claude.exe"
            ]
        })

        let result = monitor.probe()
        try expect(result.hasClaudeProcess, "expected anthropic-ai/claude-code path to match")
        try expect(result.matchedRows.count == 1, "expected one matched row")
    }

    private static func testNpxInvocation() throws {
        let monitor = ProcessMonitor(processRows: {
            [
                "12345 node npx @anthropic-ai/claude-code"
            ]
        })

        let result = monitor.probe()
        try expect(result.hasClaudeProcess, "expected npx @anthropic-ai/claude-code to match")
        try expect(result.matchedRows.count == 1, "expected one matched row")
    }

    private static func testVSCodeExtensionSpawnedProcess() throws {
        let monitor = ProcessMonitor(processRows: {
            [
                "12345 claude.exe /path/to/vscode/extension/claude-code/bin/claude.exe"
            ]
        })

        let result = monitor.probe()
        try expect(result.hasClaudeProcess, "expected VSCode extension claude.exe to match")
        try expect(result.matchedRows.count == 1, "expected one matched row")
    }

    private static func testNoFalsePositiveOnRelatedBinaries() throws {
        let monitor = ProcessMonitor(processRows: {
            [
                "12345 node /usr/local/bin/anthropic-tool"
            ]
        })

        let result = monitor.probe()
        try expect(!result.hasClaudeProcess, "expected anthropic-tool NOT to match")
        try expect(result.matchedRows.count == 0, "expected zero matched rows")
    }

    // MARK: - SessionFileProbe

    private static func testSessionFileBusyStatus() throws {
        let probe = SessionFileProbe(contentProvider: { _ in
            """
            {"pid":12345,"status":"busy","sessionId":"abc","cwd":"/tmp"}
            """
        })

        let result = probe.probe(pid: 12345)

        try expect(result.status == "busy", "expected busy, got \(result.status ?? "nil")")
        try expect(result.errorSummary == nil, "unexpected error: \(result.errorSummary ?? "")")
    }

    private static func testSessionFileIdleStatus() throws {
        let probe = SessionFileProbe(contentProvider: { _ in
            """
            {"pid":12346,"status":"idle","sessionId":"def","cwd":"/tmp"}
            """
        })

        let result = probe.probe(pid: 12346)

        try expect(result.status == "idle", "expected idle, got \(result.status ?? "nil")")
        try expect(result.errorSummary == nil, "unexpected error: \(result.errorSummary ?? "")")
    }

    private static func testSessionFileWaitingStatus() throws {
        let probe = SessionFileProbe(contentProvider: { _ in
            """
            {"pid":12347,"status":"waiting","sessionId":"ghi","cwd":"/tmp"}
            """
        })

        let result = probe.probe(pid: 12347)

        try expect(result.status == "waiting", "expected waiting, got \(result.status ?? "nil")")
        try expect(result.errorSummary == nil, "unexpected error: \(result.errorSummary ?? "")")
    }

    private static func testSessionFileMissingStatus() throws {
        let probe = SessionFileProbe(contentProvider: { _ in
            """
            {"pid":12348,"sessionId":"jkl","cwd":"/tmp"}
            """
        })

        let result = probe.probe(pid: 12348)

        try expect(result.status == nil, "expected nil status, got \(result.status ?? "nil")")
        try expect(result.errorSummary == nil, "unexpected error: \(result.errorSummary ?? "")")
    }

    private static func testSessionFileNotFound() throws {
        let probe = SessionFileProbe(contentProvider: { _ in nil })

        let result = probe.probe(pid: 99999)

        try expect(result.status == nil, "expected nil status for missing file")
        try expect(result.errorSummary != nil, "expected error for missing file")
        try expect(result.errorSummary!.contains("not found"), "expected 'not found' in error, got: \(result.errorSummary!)")
    }

    private static func testSessionFileMalformedJSON() throws {
        let probe = SessionFileProbe(contentProvider: { _ in
            "{not valid json"
        })

        let result = probe.probe(pid: 12350)

        try expect(result.status == nil, "expected nil status for malformed JSON")
        try expect(result.errorSummary != nil, "expected error for malformed JSON")
    }

    // MARK: - TranscriptReader

    private static func testTranscriptLastAssistant() throws {
        let reader = TranscriptReader(contentProvider: { _ in
            """
            {"type":"user","message":{"content":"hello"}}
            {"type":"assistant","message":{"content":"hi"}}
            """
        })

        let result = reader.probe(sessionId: "test-session", cwd: "/test/path")

        try expect(result.lastEntryType == "assistant", "expected assistant, got \(result.lastEntryType ?? "nil")")
        try expect(result.errorSummary == nil, "unexpected error: \(result.errorSummary ?? "")")
    }

    private static func testTranscriptLastUser() throws {
        let reader = TranscriptReader(contentProvider: { _ in
            """
            {"type":"assistant","message":{"content":"hi"}}
            {"type":"user","message":{"content":"hello again"}}
            """
        })

        let result = reader.probe(sessionId: "test-session", cwd: "/test/path")

        try expect(result.lastEntryType == "user", "expected user, got \(result.lastEntryType ?? "nil")")
        try expect(result.errorSummary == nil, "unexpected error: \(result.errorSummary ?? "")")
    }

    private static func testTranscriptLastThinking() throws {
        let reader = TranscriptReader(contentProvider: { _ in
            """
            {"type":"user","message":{"content":"solve this"}}
            {"type":"thinking","message":{"content":"I need to think about this"}}
            """
        })

        let result = reader.probe(sessionId: "test-session", cwd: "/test/path")

        try expect(result.lastEntryType == "thinking", "expected thinking, got \(result.lastEntryType ?? "nil")")
        try expect(result.errorSummary == nil, "unexpected error: \(result.errorSummary ?? "")")
    }

    private static func testTranscriptMalformedLine() throws {
        let reader = TranscriptReader(contentProvider: { _ in
            """
            not valid json at all
            {"type":"assistant","message":{"content":"valid line"}}
            """
        })

        let result = reader.probe(sessionId: "test-session", cwd: "/test/path")

        try expect(result.lastEntryType == "assistant", "expected assistant after malformed line, got \(result.lastEntryType ?? "nil")")
        try expect(result.errorSummary == nil, "unexpected error: \(result.errorSummary ?? "")")
    }

    private static func testTranscriptEmptyFile() throws {
        let reader = TranscriptReader(contentProvider: { _ in "" })

        let result = reader.probe(sessionId: "test-session", cwd: "/test/path")

        try expect(result.lastEntryType == nil, "expected nil for empty file, got \(result.lastEntryType ?? "nil")")
        try expect(result.errorSummary == nil, "unexpected error: \(result.errorSummary ?? "")")
    }

    private static func testTranscriptIgnoresUIState() throws {
        let reader = TranscriptReader(contentProvider: { _ in
            """
            {"type":"assistant","message":{"content":"done"}}
            {"type":"permission-mode"}
            """
        })

        let result = reader.probe(sessionId: "test-session", cwd: "/test/path")

        try expect(result.lastEntryType == "assistant", "expected assistant ignoring permission-mode, got \(result.lastEntryType ?? "nil")")
        try expect(result.errorSummary == nil, "unexpected error: \(result.errorSummary ?? "")")
    }

    // MARK: - SessionStore
    private static func preservesStatusStartTimeForSameStatus() throws {
        let initialTime = Date(timeIntervalSinceReferenceDate: 5_000)
        let later = initialTime.addingTimeInterval(30)
        let store = SessionStore(
            initial: SessionSnapshot(
                status: .running,
                projectName: "Demo",
                summary: "Running command",
                statusStartedAt: initialTime,
                lastObservedAt: initialTime,
                confidence: 0.9,
                fingerprint: "a"
            )
        )

        store.apply(
            SessionSnapshot(
                status: .running,
                projectName: "Demo",
                summary: "Still running",
                statusStartedAt: later,
                lastObservedAt: later,
                confidence: 0.9,
                fingerprint: "b"
            )
        )

        try expect(store.snapshot.statusStartedAt == initialTime, "expected status start to be preserved")
        try expect(store.snapshot.summary == "Still running", "expected latest summary")
    }

    private static func resetsStatusStartTimeWhenStatusChanges() throws {
        let initialTime = Date(timeIntervalSinceReferenceDate: 6_000)
        let later = initialTime.addingTimeInterval(30)
        let store = SessionStore(
            initial: SessionSnapshot(
                status: .running,
                projectName: "Demo",
                summary: "Running command",
                statusStartedAt: initialTime,
                lastObservedAt: initialTime,
                confidence: 0.9
            )
        )

        store.apply(
            SessionSnapshot(
                status: .waiting,
                projectName: "Demo",
                summary: "Waiting for user input or approval",
                statusStartedAt: later,
                lastObservedAt: later,
                confidence: 0.9
            )
        )

        try expect(store.snapshot.statusStartedAt == later, "expected status start to reset")
        try expect(store.snapshot.status == .waiting, "expected waiting status")
    }

    private static func expect(_ condition: Bool, _ message: String) throws {
        if !condition {
            throw CheckFailure(message)
        }
    }
}

private struct CheckFailure: Error, CustomStringConvertible {
    let description: String

    init(_ description: String) {
        self.description = description
    }
}

private struct CheckSuite {
    private var failures: [String] = []

    mutating func run(_ name: String, _ check: () throws -> Void) {
        do {
            try check()
            print("PASS \(name)")
        } catch {
            failures.append("\(name): \(error)")
            print("FAIL \(name): \(error)")
        }
    }

    func finish() -> Never {
        if failures.isEmpty {
            print("All core checks passed")
            exit(0)
        }

        print("\n\(failures.count) check(s) failed")
        for failure in failures {
            print("- \(failure)")
        }
        exit(1)
    }
}
