// ---metadata---
// @file Tests/TouchbarCoreTests/BarLayoutTests.swift
// @description Full-width bar layout (TCH-01): the R button owns the last 52 pt, the content ends 8 pt before it.
// @layer test
// @depends TouchbarCore (BarLayout), docs/active/touchbar/strip-widget/strip-widget-01.md in the workspace
// last-updated: 2026-12-29
// last-model: claude-opus-5-6
// last-change: create (TCH-01)
// ---metadata---

import Testing
@testable import TouchbarCore

struct BarLayoutTests {
    @Test("AC2: a touch on the right end is the hide button")
    func rightEndHides() {
        let l = BarLayout(width: 1000)
        #expect(l.contentWidth == 940)
        #expect(l.isHideButton(x: 960))
        #expect(!l.isContent(x: 960))
        #expect(!l.isHideButton(x: 940))
        #expect(l.isContent(x: 10))
    }

    @Test("AC2: no point belongs to both areas")
    func areasDoNotOverlap() {
        let l = BarLayout(width: 1000)
        for x in stride(from: 0.0, through: 1000, by: 1) {
            #expect(!(l.isHideButton(x: x) && l.isContent(x: x)))
        }
    }
}
