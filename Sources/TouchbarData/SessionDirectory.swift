// ---metadata---
// @file Sources/TouchbarData/SessionDirectory.swift
// @description Reads and watches the state contract v1 folder (~/.rheingold/touchbar/v1/sessions, base from RHEINGOLD_TOUCHBAR_DIR) written by the hook command or the rheingold touchbar rule; read only, never deletes (the writer sweeps).
// @layer data
// @depends TouchbarCore (ContractV1, SessionSource), DirectoryWatcher.swift, adr/0002-state-contract-v1.md
// last-updated: 2026-12-29
// last-model: claude-opus-5-6
// last-change: isConnected (TCH-05); earlier: create (slice 1d, replaces LegacyClaudebarSource)
// ---metadata---

import Foundation
import TouchbarCore

public final class SessionDirectory: SessionSource {
    private let dir: URL
    private var watcher: DirectoryWatcher?

    /// Base folder: env RHEINGOLD_TOUCHBAR_DIR, else ~/.rheingold/touchbar.
    public static func defaultBase(env: [String: String] = ProcessInfo.processInfo.environment) -> URL {
        if let custom = env["RHEINGOLD_TOUCHBAR_DIR"], !custom.isEmpty { return URL(fileURLWithPath: custom) }
        return FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent(".rheingold/touchbar")
    }

    public init(base: URL = SessionDirectory.defaultBase()) {
        dir = base.appendingPathComponent(ContractV1.sessionsPath)
    }

    /// False until a writer made the folder with its first record; the app itself never makes it (ADR 0012).
    public var isConnected: Bool { FileManager.default.fileExists(atPath: dir.path) }

    public func load() -> [SessionRecord] {
        let names = (try? FileManager.default.contentsOfDirectory(atPath: dir.path)) ?? []
        return names.filter { $0.hasSuffix(".json") }.compactMap { name in
            guard let data = try? Data(contentsOf: dir.appendingPathComponent(name)) else { return nil }
            return ContractV1.decode(data)
        }
    }

    public func watch(onChange: @escaping () -> Void) {
        watcher = DirectoryWatcher(url: dir, onChange: onChange)
    }
}
