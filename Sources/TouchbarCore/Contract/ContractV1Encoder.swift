// ---metadata---
// @file Sources/TouchbarCore/Contract/ContractV1Encoder.swift
// @description Writes one session record as state contract v1 JSON, the counterpart of ContractV1.decode; optional fields without a value are left out, tool and turnStartedAt are written as null.
// @layer business
// @depends Contract/ContractV1.swift, adr/0002-state-contract-v1.md
// last-updated: 2026-12-29
// last-model: claude-opus-5-6
// last-change: create (TCH-05)
// ---metadata---

import Foundation

extension ContractV1 {
    public static func encode(_ r: SessionRecord) -> Data? {
        var json: [String: Any] = [
            "v": version, "host": r.host.rawValue, "session": r.session, "cwd": r.cwd,
            "phase": r.phase.rawValue, "phaseSince": r.phaseSince, "updatedAt": r.updatedAt,
            "turnStartedAt": r.turnStartedAt ?? NSNull(), "tool": r.tool ?? NSNull(),
            "child": r.child, "inWorkspace": true,
        ]
        if let o = r.origin {
            var origin: [String: Any] = ["pids": o.pids]
            if let id = o.bundleId { origin["bundleId"] = id }
            json["origin"] = origin
        }
        if let t = r.transcript { json["transcript"] = t }
        if let m = r.model { json["model"] = m }
        return try? JSONSerialization.data(withJSONObject: json, options: [.sortedKeys, .withoutEscapingSlashes])
    }
}
