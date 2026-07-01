import Foundation

public struct TranscriptReader: Sendable {
    private let contentProvider: @Sendable (String) -> String?
    private let lineCount: Int

    public init(lineCount: Int = 20) {
        self.lineCount = lineCount
        self.contentProvider = { path in
            guard let data = FileManager.default.contents(atPath: path) else {
                return nil
            }
            return String(decoding: data, as: UTF8.self)
        }
    }

    public init(contentProvider: @escaping @Sendable (String) -> String?, lineCount: Int = 20) {
        self.contentProvider = contentProvider
        self.lineCount = lineCount
    }

    public func probe(sessionId: String, cwd: String) -> TranscriptProbeResult {
        let encodedCwd = encodeCwd(cwd)
        let homeDir = NSHomeDirectory()
        let transcriptPath = "\(homeDir)/.claude/projects/\(encodedCwd)/\(sessionId).jsonl"

        guard let content = contentProvider(transcriptPath) else {
            return TranscriptProbeResult(
                lastEntryType: nil,
                errorSummary: "Transcript file not found at \(transcriptPath)"
            )
        }

        let lines = content.split(separator: "\n", omittingEmptySubsequences: true)
        let lastN = lines.suffix(lineCount)

        var lastConversationType: String?
        let conversationTypes: Set<String> = ["user", "assistant", "system", "progress", "thinking"]

        for line in lastN {
            guard let lineData = String(line).data(using: .utf8) else { continue }
            do {
                guard let json = try JSONSerialization.jsonObject(with: lineData) as? [String: Any] else { continue }
                if let entryType = json["type"] as? String, conversationTypes.contains(entryType) {
                    lastConversationType = entryType
                }
            } catch {
                continue
            }
        }

        return TranscriptProbeResult(
            lastEntryType: lastConversationType,
            errorSummary: nil
        )
    }

    private func encodeCwd(_ cwd: String) -> String {
        return cwd.map { char in
            if char.isLetter || char.isNumber {
                return String(char)
            } else {
                return "-"
            }
        }.joined()
    }
}
