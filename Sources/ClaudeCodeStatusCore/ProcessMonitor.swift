import Foundation

public struct ProcessMonitor: Sendable {
    private let probeProvider: @Sendable () -> ProcessProbeResult

    public init(timeout: TimeInterval = 0.8) {
        self.probeProvider = {
            Self.loadProcessRows(timeout: timeout)
        }
    }

    public init(processRows: @escaping @Sendable () -> [String]) {
        self.probeProvider = {
            Self.probeResult(from: processRows())
        }
    }

    public func hasClaudeCodeProcess() -> Bool {
        probe().hasClaudeProcess
    }

    public func probe() -> ProcessProbeResult {
        probeProvider()
    }

    public func processRows() -> [String] {
        probe().matchedRows
    }

    private static func loadProcessRows(timeout: TimeInterval) -> ProcessProbeResult {
        let process = Process()
        process.executableURL = URL(fileURLWithPath: "/bin/ps")
        process.arguments = ["-axo", "pid=,comm=,args="]

        let outputPipe = Pipe()
        let errorPipe = Pipe()
        process.standardOutput = outputPipe
        process.standardError = errorPipe

        let semaphore = DispatchSemaphore(value: 0)
        process.terminationHandler = { _ in
            semaphore.signal()
        }

        do {
            try process.run()
        } catch {
            return ProcessProbeResult(
                hasClaudeProcess: false,
                matchedRows: [],
                errorSummary: "Process scan failed: \(error.localizedDescription)",
                timedOut: false
            )
        }

        // Read stdout concurrently to prevent pipe buffer deadlock.
        // macOS pipe buffers are ~64 KB, but `ps -ax` output routinely
        // exceeds 120 KB.  If we wait for termination before reading,
        // the process blocks when the buffer fills, causing the timeout
        // to fire on every scan.
        var outputData = Data()
        let readerQueue = DispatchQueue(label: "ClaudeCodeStatus.ps-reader")
        let readerDone = DispatchSemaphore(value: 0)
        readerQueue.async {
            outputData = outputPipe.fileHandleForReading.readDataToEndOfFile()
            readerDone.signal()
        }

        let waitResult = semaphore.wait(timeout: .now() + timeout)
        if waitResult == .timedOut {
            process.terminate()
            _ = readerDone.wait(timeout: .now() + timeout)
            return ProcessProbeResult(
                hasClaudeProcess: false,
                matchedRows: [],
                errorSummary: "Process scan timed out",
                timedOut: true
            )
        }

        _ = readerDone.wait(timeout: .now() + timeout)

        guard process.terminationStatus == 0 else {
            let stderr = String(decoding: errorPipe.fileHandleForReading.readDataToEndOfFile(), as: UTF8.self)
                .trimmingCharacters(in: .whitespacesAndNewlines)
            let summary = stderr.isEmpty ? "Process scan failed" : stderr
            return ProcessProbeResult(
                hasClaudeProcess: false,
                matchedRows: [],
                errorSummary: summary,
                timedOut: false
            )
        }

        let output = String(decoding: outputData, as: UTF8.self)
        let rows = output
            .split(separator: "\n")
            .map(String.init)

        return probeResult(from: rows)
    }

    private static func probeResult(from rows: [String]) -> ProcessProbeResult {
        let matches = rows.filter(Self.looksLikeClaudeCodeProcess)
        let pids = matches.compactMap { row -> pid_t? in
            let trimmed = row.trimmingCharacters(in: .whitespaces)
            guard let firstField = trimmed.split(separator: " ", omittingEmptySubsequences: true).first,
                  let pid = pid_t(String(firstField)) else {
                return nil
            }
            return pid
        }
        return ProcessProbeResult(
            hasClaudeProcess: !matches.isEmpty,
            matchedRows: matches,
            errorSummary: nil,
            timedOut: false,
            pids: pids
        )
    }

    static func looksLikeClaudeCodeProcess(_ row: String) -> Bool {
        let lowered = row.lowercased()

        if lowered.contains("claudecodestatusfloat") {
            return false
        }

        let fields = lowered.split(separator: " ", omittingEmptySubsequences: true)
        let command = fields.dropFirst().first.map(String.init) ?? ""
        let executableName = URL(fileURLWithPath: command).lastPathComponent

        return executableName == "claude"
            || executableName == "claude.exe"
            || lowered.contains("claude-code")
            || lowered.contains("claude code")
            || (lowered.contains("anthropic") && lowered.contains("claude"))
            || lowered.contains("anthropic-ai/claude-code")
            || (executableName == "node" && lowered.contains("claude"))
            || lowered.components(separatedBy: " ").dropFirst(2).joined(separator: " ").contains("claude")
    }
}
