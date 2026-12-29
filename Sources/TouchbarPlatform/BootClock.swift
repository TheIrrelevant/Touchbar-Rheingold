// ---metadata---
// @file Sources/TouchbarPlatform/BootClock.swift
// @description Wall-clock time of the last boot from sysctl kern.boottime; sleep does not shift it (ProcessInfo.systemUptime counts awake time only).
// @layer infra
// @depends Foundation (Darwin sysctl), ADR 0010 amendment 3
// last-updated: 2026-12-12
// last-model: claude-opus-5-5
// last-change: create (Codex close rules, boot rule)
// ---metadata---

import Foundation

public enum BootClock {
    /// Epoch milliseconds of the last boot; 0 when sysctl fails (the boot rule then never hides a record).
    public static func epochMs() -> Int64 {
        var tv = timeval()
        var size = MemoryLayout<timeval>.stride
        var mib: [Int32] = [CTL_KERN, KERN_BOOTTIME]
        guard sysctl(&mib, 2, &tv, &size, nil, 0) == 0, tv.tv_sec > 0 else { return 0 }
        return Int64(tv.tv_sec) * 1000 + Int64(tv.tv_usec) / 1000
    }
}
