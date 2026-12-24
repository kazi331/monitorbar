import Foundation

// All subprocesses run on one serial queue, never on the UI thread.
final class DDCWorker: @unchecked Sendable {
    private let queue = DispatchQueue(label: "MonitorBar.ddc")
    private let executable: URL

    init() {
        let env = ProcessInfo.processInfo.environment["M1DDC_PATH"]
        let bundled = Bundle.main.bundleURL.appendingPathComponent("Contents/Resources/m1ddc").path
        let candidates = [env, bundled, "/opt/homebrew/bin/m1ddc", "/usr/local/bin/m1ddc"].compactMap { $0 }
        let path = candidates.first { FileManager.default.isExecutableFile(atPath: $0) } ?? bundled
        executable = URL(fileURLWithPath: path)
    }

    private func run(_ args: [String]) throws -> String {
        guard FileManager.default.isExecutableFile(atPath: executable.path) else {
            throw DDCError("m1ddc not found. See README for setup.")
        }
        let process = Process()
        let output = Pipe()
        process.executableURL = executable
        process.arguments = args
        process.standardOutput = output
        process.standardError = FileHandle.nullDevice
        try process.run()
        let data = output.fileHandleForReading.readDataToEndOfFile()
        process.waitUntilExit()
        guard process.terminationStatus == 0 else {
            throw DDCError("DDC command failed. Check the monitor connection.")
        }
        return String(decoding: data, as: UTF8.self).trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private func number(_ args: [String]) throws -> Int {
        let output = try run(args)
        guard let n = Int(output), n >= 0 else { throw DDCError("Invalid DDC response.") }
        return n
    }

    func displays() async throws -> [Monitor] {
        try await withCheckedThrowingContinuation { continuation in
            queue.async {
                do {
                    let output = try self.run(["display", "list"])
                    // m1ddc may prefix display entries with #.
                    let regex = try NSRegularExpression(pattern: #"(?m)^\s*#?\s*\[(\d+)\]\s*(.+)$"#)
                    let ns = output as NSString
                    let matches = regex.matches(in: output, range: NSRange(location: 0, length: ns.length))
                    var result: [Monitor] = []
                    for match in matches {
                        guard let id = Int(ns.substring(with: match.range(at: 1))) else { continue }
                        let name = ns.substring(with: match.range(at: 2))
                            .replacingOccurrences(of: #"\s+\([0-9A-Fa-f-]{36}\)$"#, with: "", options: .regularExpression)
                        var monitor = Monitor(id: id, name: name)
                        let prefix = ["display", String(id)]
                        if let max = try? self.number(prefix + ["max", "luminance"]), max > 0,
                           let current = try? self.number(prefix + ["get", "luminance"]) {
                            monitor.maximum = max
                            monitor.raw = min(current, max)
                        }
                        result.append(monitor)
                    }
                    continuation.resume(returning: result)
                } catch { continuation.resume(throwing: error) }
            }
        }
    }

    func set(id: Int, raw: Int) async throws {
        try await withCheckedThrowingContinuation { (continuation: CheckedContinuation<Void, Error>) in
            queue.async {
                do {
                    _ = try self.run(["display", String(id), "set", "luminance", String(raw)])
                    continuation.resume()
                } catch { continuation.resume(throwing: error) }
            }
        }
    }
}

struct DDCError: LocalizedError {
    let message: String
    init(_ message: String) { self.message = message }
    var errorDescription: String? { message }
}
