import Foundation

public enum ClaudeSessionStatus: String, CaseIterable, Sendable {
    case offline
    case active
    case running
    case waiting
    case stale
    case unknown
    case thinking
    case processing
    case done
}

public struct SessionSnapshot: Equatable, Sendable {
    public let status: ClaudeSessionStatus
    public let projectName: String?
    public let summary: String
    public let statusStartedAt: Date
    public let lastObservedAt: Date
    public let confidence: Double
    public let fingerprint: String

    public init(
        status: ClaudeSessionStatus,
        projectName: String?,
        summary: String,
        statusStartedAt: Date,
        lastObservedAt: Date,
        confidence: Double,
        fingerprint: String = ""
    ) {
        self.status = status
        self.projectName = projectName
        self.summary = summary
        self.statusStartedAt = statusStartedAt
        self.lastObservedAt = lastObservedAt
        self.confidence = confidence
        self.fingerprint = fingerprint
    }
}

public struct ObservedWindow: Equatable, Sendable {
    public let appName: String
    public let title: String

    public init(appName: String, title: String) {
        self.appName = appName
        self.title = title
    }
}

public struct ProcessProbeResult: Equatable, Sendable {
    public let hasClaudeProcess: Bool
    public let matchedRows: [String]
    public let errorSummary: String?
    public let timedOut: Bool
    public let pids: [pid_t]

    public init(
        hasClaudeProcess: Bool,
        matchedRows: [String],
        errorSummary: String?,
        timedOut: Bool,
        pids: [pid_t] = []
    ) {
        self.hasClaudeProcess = hasClaudeProcess
        self.matchedRows = matchedRows
        self.errorSummary = errorSummary
        self.timedOut = timedOut
        self.pids = pids
    }
}

public struct WindowProbeResult: Equatable, Sendable {
    public let authorized: Bool
    public let windows: [ObservedWindow]
    public let errorSummary: String?

    public init(
        authorized: Bool,
        windows: [ObservedWindow],
        errorSummary: String?
    ) {
        self.authorized = authorized
        self.windows = windows
        self.errorSummary = errorSummary
    }
}

public struct SessionObservation: Equatable, Sendable {
    public let process: ProcessProbeResult
    public let windows: WindowProbeResult
    public let now: Date
    public let sessionFile: SessionFileProbeResult?
    public let transcript: TranscriptProbeResult?

    public init(
        process: ProcessProbeResult,
        windows: WindowProbeResult,
        now: Date = Date(),
        sessionFile: SessionFileProbeResult? = nil,
        transcript: TranscriptProbeResult? = nil
    ) {
        self.process = process
        self.windows = windows
        self.now = now
        self.sessionFile = sessionFile
        self.transcript = transcript
    }
}

public struct SessionFileProbeResult: Equatable, Sendable {
    public let status: String?
    public let errorSummary: String?
    public let pid: pid_t?

    public init(status: String?, errorSummary: String?, pid: pid_t?) {
        self.status = status
        self.errorSummary = errorSummary
        self.pid = pid
    }
}

public struct TranscriptProbeResult: Equatable, Sendable {
    public let lastEntryType: String?
    public let errorSummary: String?

    public init(lastEntryType: String?, errorSummary: String?) {
        self.lastEntryType = lastEntryType
        self.errorSummary = errorSummary
    }
}
