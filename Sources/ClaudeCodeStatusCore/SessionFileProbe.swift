import Foundation

public struct SessionFileProbe: Sendable {
    private let contentProvider: @Sendable (pid_t) -> String?

    public init() {
        self.contentProvider = { pid in
            let homeDir = NSHomeDirectory()
            let sessionPath = "\(homeDir)/.claude/sessions/\(pid).json"
            guard let data = FileManager.default.contents(atPath: sessionPath) else {
                return nil
            }
            return String(decoding: data, as: UTF8.self)
        }
    }

    public init(contentProvider: @escaping @Sendable (pid_t) -> String?) {
        self.contentProvider = contentProvider
    }

    public func probe(pid: pid_t) -> SessionFileProbeResult {
        guard let content = contentProvider(pid) else {
            return SessionFileProbeResult(
                status: nil,
                errorSummary: "Session file not found for pid \(pid)",
                pid: pid
            )
        }

        guard let data = content.data(using: .utf8) else {
            return SessionFileProbeResult(
                status: nil,
                errorSummary: "Session file content is not valid UTF-8",
                pid: pid
            )
        }

        do {
            guard let json = try JSONSerialization.jsonObject(with: data) as? [String: Any] else {
                return SessionFileProbeResult(
                    status: nil,
                    errorSummary: "Session file JSON is not a valid object",
                    pid: pid
                )
            }

            let status = json["status"] as? String
            return SessionFileProbeResult(
                status: status,
                errorSummary: nil,
                pid: pid
            )
        } catch {
            return SessionFileProbeResult(
                status: nil,
                errorSummary: "Session file JSON parsing failed: \(error.localizedDescription)",
                pid: pid
            )
        }
    }
}
