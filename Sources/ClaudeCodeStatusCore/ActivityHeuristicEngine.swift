import Foundation

public struct ActivityHeuristicEngine: Sendable {
    private let offlineThreshold: TimeInterval
    private let staleThreshold: TimeInterval

    public init(
        offlineThreshold: TimeInterval = 10,
        staleThreshold: TimeInterval = 600
    ) {
        self.offlineThreshold = offlineThreshold
        self.staleThreshold = staleThreshold
    }

    public func evaluate(
        observation: SessionObservation,
        previous: SessionSnapshot?
    ) -> SessionSnapshot {
        let observedWindows = observation.windows.windows
        let fingerprint = Self.fingerprint(for: observedWindows)

        if let processError = observation.process.errorSummary {
            if let previous, previous.status != .unknown, previous.status != .offline {
                return SessionSnapshot(
                    status: previous.status,
                    projectName: previous.projectName,
                    summary: processError,
                    statusStartedAt: previous.statusStartedAt,
                    lastObservedAt: previous.lastObservedAt,
                    confidence: min(previous.confidence, 0.45),
                    fingerprint: previous.fingerprint
                )
            }

            return SessionSnapshot(
                status: .unknown,
                projectName: previous?.projectName,
                summary: processError,
                statusStartedAt: previous?.status == .unknown ? previous!.statusStartedAt : observation.now,
                lastObservedAt: observation.now,
                confidence: observation.process.timedOut ? 0.2 : 0.3,
                fingerprint: fingerprint
            )
        }

        guard observation.process.hasClaudeProcess else {
            return SessionSnapshot(
                status: .offline,
                projectName: nil,
                summary: "Claude Code is not running",
                statusStartedAt: previous?.status == .offline ? previous!.statusStartedAt : observation.now,
                lastObservedAt: observation.now,
                confidence: 0.95,
                fingerprint: fingerprint
            )
        }

        let projectName = Self.projectName(from: observedWindows) ?? previous?.projectName
        let lastObservedAt = lastObservedAt(
            currentFingerprint: fingerprint,
            previous: previous,
            now: observation.now
        )

        // ---- Session file status (primary signal, checked before Accessibility) ----

        if let sessionStatus = observation.sessionFile?.status {
            switch sessionStatus {
            case "busy":
                return snapshot(
                    status: .running,
                    projectName: projectName,
                    summary: "Claude Code is busy",
                    confidence: 0.85,
                    fingerprint: fingerprint,
                    lastObservedAt: lastObservedAt,
                    observation: observation,
                    previous: previous
                )
            case "waiting":
                return snapshot(
                    status: .waiting,
                    projectName: projectName,
                    summary: "Claude Code waiting for next input",
                    confidence: 0.85,
                    fingerprint: fingerprint,
                    lastObservedAt: lastObservedAt,
                    observation: observation,
                    previous: previous
                )
            case "idle":
                return snapshot(
                    status: .done,
                    projectName: projectName,
                    summary: "Claude Code is done — waiting for next input",
                    confidence: 0.85,
                    fingerprint: fingerprint,
                    lastObservedAt: lastObservedAt,
                    observation: observation,
                    previous: previous
                )
            default:
                break // fall through to window title heuristics
            }
        }

        // ---- Transcript status (fallback) ----

        if let entryType = observation.transcript?.lastEntryType {
            switch entryType {
            case "thinking", "progress":
                return snapshot(
                    status: .thinking,
                    projectName: projectName,
                    summary: "Claude Code is thinking",
                    confidence: 0.80,
                    fingerprint: fingerprint,
                    lastObservedAt: lastObservedAt,
                    observation: observation,
                    previous: previous
                )
            case "assistant":
                return snapshot(
                    status: .done,
                    projectName: projectName,
                    summary: "Claude Code finished responding",
                    confidence: 0.80,
                    fingerprint: fingerprint,
                    lastObservedAt: lastObservedAt,
                    observation: observation,
                    previous: previous
                )
            case "user":
                return snapshot(
                    status: .processing,
                    projectName: projectName,
                    summary: "Claude Code is processing your request",
                    confidence: 0.80,
                    fingerprint: fingerprint,
                    lastObservedAt: lastObservedAt,
                    observation: observation,
                    previous: previous
                )
            default:
                break // fall through to window title heuristics
            }
        }

        guard observation.windows.authorized else {
            return snapshot(
                status: .active,
                projectName: previous?.projectName,
                summary: observation.windows.errorSummary ?? "Claude process detected; grant Accessibility for project and window status",
                confidence: 0.58,
                fingerprint: fingerprint,
                observation: observation,
                previous: previous
            )
        }

        if let previous,
           !fingerprint.isEmpty,
           previous.fingerprint == fingerprint,
           observation.now.timeIntervalSince(previous.lastObservedAt) >= staleThreshold {
            return SessionSnapshot(
                status: .stale,
                projectName: projectName,
                summary: "No observable change for more than 10 minutes",
                statusStartedAt: previous.statusStartedAt,
                lastObservedAt: previous.lastObservedAt,
                confidence: 0.7,
                fingerprint: fingerprint
            )
        }

        let searchable = observedWindows
            .map { "\($0.appName) \($0.title)" }
            .joined(separator: " ")
            .lowercased()

        // ---- Window title heuristics (last resort) ----

        if Self.containsAny(searchable, words: Self.waitingWords) {
            return snapshot(
                status: .waiting,
                projectName: projectName,
                summary: "Waiting for user input or approval",
                confidence: 0.85,
                fingerprint: fingerprint,
                lastObservedAt: lastObservedAt,
                observation: observation,
                previous: previous
            )
        }

        if Self.containsAny(searchable, words: Self.runningWords) {
            return snapshot(
                status: .running,
                projectName: projectName,
                summary: "Running command",
                confidence: 0.78,
                fingerprint: fingerprint,
                lastObservedAt: lastObservedAt,
                observation: observation,
                previous: previous
            )
        }

        return snapshot(
            status: .active,
            projectName: projectName,
            summary: observation.windows.errorSummary ?? "Claude Code session is active",
            confidence: observedWindows.isEmpty ? 0.55 : 0.72,
            fingerprint: fingerprint,
            lastObservedAt: lastObservedAt,
            observation: observation,
            previous: previous
        )
    }

    private func snapshot(
        status: ClaudeSessionStatus,
        projectName: String?,
        summary: String,
        confidence: Double,
        fingerprint: String,
        lastObservedAt: Date? = nil,
        observation: SessionObservation,
        previous: SessionSnapshot?
    ) -> SessionSnapshot {
        SessionSnapshot(
            status: status,
            projectName: projectName,
            summary: summary,
            statusStartedAt: previous?.status == status ? previous!.statusStartedAt : observation.now,
            lastObservedAt: lastObservedAt ?? observation.now,
            confidence: confidence,
            fingerprint: fingerprint
        )
    }

    private func lastObservedAt(
        currentFingerprint: String,
        previous: SessionSnapshot?,
        now: Date
    ) -> Date {
        guard let previous,
              !currentFingerprint.isEmpty,
              previous.fingerprint == currentFingerprint else {
            return now
        }

        return previous.lastObservedAt
    }

    private static func fingerprint(for windows: [ObservedWindow]) -> String {
        windows
            .map { "\($0.appName)|\($0.title)" }
            .sorted()
            .joined(separator: "\n")
    }

    private static func projectName(from windows: [ObservedWindow]) -> String? {
        for window in windows {
            let parts = window.title
                .split(separator: "-", omittingEmptySubsequences: true)
                .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }

            guard let candidate = parts.last, candidate.count > 1 else {
                continue
            }

            let lowered = candidate.lowercased()
            if lowered.contains("claude code") || containsAny(lowered, words: waitingWords + runningWords) {
                continue
            }

            return candidate
        }

        return nil
    }

    private static func containsAny(_ text: String, words: [String]) -> Bool {
        words.contains { text.contains($0) }
    }

    private static let waitingWords = [
        "approval",
        "permission",
        "input",
        "confirm",
        "waiting",
        "allow",
        "authorize",
        "需要",
        "等待",
        "确认",
        "授权"
    ]

    private static let runningWords = [
        "running",
        "executing",
        "installing",
        "building",
        "testing",
        "npm ",
        "swift ",
        "cargo ",
        "python ",
        "pass ",
        "tool call"
    ]
}
