// ---metadata---
// @file Sources/TouchbarPlatform/HookProcess.swift
// @description Process side of the hook command: the program that called it (parent processes, bundle id) for tap-to-jump, whether a pid is a running Touchbar Rheingold, and the start of the app bundle this binary lies in.
// @layer infra
// @depends Foundation (Darwin libproc), AppFocus.swift (parentPid), adr/0012-standalone-hook.md
// last-updated: 2026-12-29
// last-model: claude-opus-5-6
// last-change: create (TCH-05)
// ---metadata---

import Foundation

public enum HookProcess {
    /// Bundle id that macOS passes down to a terminal or editor, and up to twelve parent processes.
    public static func origin(env: [String: String] = ProcessInfo.processInfo.environment) -> (bundleId: String?, pids: [Int32]) {
        var pids: [Int32] = []
        var pid = getppid()
        while pid > 1, pids.count < 12 {
            pids.append(pid)
            guard let parent = AppFocus.parentPid(of: pid) else { break }
            pid = parent
        }
        return (env["__CFBundleIdentifier"].flatMap { $0.isEmpty ? nil : $0 }, pids)
    }

    /// False for a pid that is gone or that another program got since.
    public static func isApp(_ pid: Int32) -> Bool {
        guard pid > 1 else { return false }
        var buffer = [CChar](repeating: 0, count: 4096)
        guard proc_pidpath(pid, &buffer, UInt32(buffer.count)) > 0 else { return false }
        return (String(cString: buffer) as NSString).lastPathComponent == "TouchbarRheingold"
    }

    /// Opens the bundle in the background and does not wait; nothing without a bundle (a bare binary).
    public static func startApp(env: [String: String] = ProcessInfo.processInfo.environment) -> Bool {
        let bundle = Bundle.main.bundleURL
        guard bundle.pathExtension == "app" else { return false }
        let open = Process()
        open.executableURL = URL(fileURLWithPath: "/usr/bin/open")
        // The app does not inherit the environment of the hook; another base folder has to be handed over.
        let base = env["RHEINGOLD_TOUCHBAR_DIR"].map { ["--env", "RHEINGOLD_TOUCHBAR_DIR=\($0)"] } ?? []
        open.arguments = ["-g"] + base + [bundle.path]
        open.standardInput = FileHandle.nullDevice
        open.standardOutput = FileHandle.nullDevice
        open.standardError = FileHandle.nullDevice
        return (try? open.run()) != nil
    }
}
