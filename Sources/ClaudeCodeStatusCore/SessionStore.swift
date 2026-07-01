import Foundation

public final class SessionStore {
    public private(set) var snapshot: SessionSnapshot

    public init(initial: SessionSnapshot = .initialUnknown()) {
        self.snapshot = initial
    }

    public func apply(_ next: SessionSnapshot) {
        if next.status == snapshot.status {
            snapshot = SessionSnapshot(
                status: next.status,
                projectName: next.projectName,
                summary: next.summary,
                statusStartedAt: snapshot.statusStartedAt,
                lastObservedAt: next.lastObservedAt,
                confidence: next.confidence,
                fingerprint: next.fingerprint
            )
        } else {
            snapshot = next
        }
    }
}

public extension SessionSnapshot {
    static func initialUnknown(now: Date = Date()) -> SessionSnapshot {
        SessionSnapshot(
            status: .unknown,
            projectName: nil,
            summary: "Scanning for Claude Code...",
            statusStartedAt: now,
            lastObservedAt: now,
            confidence: 0
        )
    }
}
