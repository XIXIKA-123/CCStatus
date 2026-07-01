import ClaudeCodeStatusCore
import Foundation

@MainActor
final class DashboardViewModel: ObservableObject {
    @Published var snapshot: SessionSnapshot = .initialUnknown()

    var statusText: String {
        if snapshot.status == .unknown && snapshot.confidence == 0 {
            return "Scanning"
        }

        return snapshot.status.displayText
    }

    var projectText: String {
        snapshot.projectName ?? "No project"
    }

    var durationText: String {
        DurationFormatter.shortString(from: snapshot.statusStartedAt, to: Date())
    }
}

enum DurationFormatter {
    static func shortString(from start: Date, to end: Date) -> String {
        let totalSeconds = max(0, Int(end.timeIntervalSince(start)))

        if totalSeconds < 60 {
            return "\(totalSeconds)s"
        }

        let minutes = totalSeconds / 60
        let remainingSeconds = totalSeconds % 60
        if minutes < 60 {
            return "\(minutes)m \(remainingSeconds)s"
        }

        let hours = minutes / 60
        return "\(hours)h \(minutes % 60)m \(remainingSeconds)s"
    }
}

extension ClaudeSessionStatus {
    var displayText: String {
        switch self {
        case .offline:
            "Offline"
        case .active:
            "Active"
        case .running:
            "Running"
        case .waiting:
            "Waiting"
        case .stale:
            "Stale"
        case .unknown:
            "Unknown"
        case .thinking:
            "Thinking"
        case .processing:
            "Processing"
        case .done:
            "Done"
        }
    }
}
