// ---metadata---
// @file Sources/TouchbarUI/Bar/ModelIcons.swift
// @description The icons that settings.ini names, SVG or picture files looked up in the folder of the user, then in the shipped one: each icon and colour is drawn once into a 2x bitmap and kept, so the 15 fps redraw only copies pixels. A missing or empty picture gives nil and the bar shows text only.
// @layer frontend
// @depends AppKit, adr/0011-settings-ini.md
// last-updated: 2026-12-29
// last-model: claude-opus-5-6
// last-change: icon files instead of model-logos.json, was ModelLogos.swift (TCH-04)
// ---metadata---

import AppKit

public final class ModelIcons {
    /// Logo edge in points inside the 24 pt mark box.
    static let side: CGFloat = 22

    private let folders: [URL]
    private var cache: [String: NSImage?] = [:]
    /// Icon files that are missing or show nothing, for the menu.
    public private(set) var failed: Set<String> = []

    public init(folders: [URL] = []) { self.folders = folders }

    /// `file` = a name in the icon folder (a path is cut to its last part); `hex` colours one-colour SVGs.
    func image(_ file: String, hex: String) -> NSImage? {
        let key = file + hex
        if let hit = cache[key] { return hit }
        let name = (file as NSString).lastPathComponent
        let data = folders.lazy.compactMap { try? Data(contentsOf: $0.appendingPathComponent(name)) }.first
        let made = data.flatMap { data -> NSImage? in
            guard name.lowercased().hasSuffix(".svg"), let text = String(data: data, encoding: .utf8) else { return Self.raster(data) }
            return Self.raster(Data(text.replacingOccurrences(of: "currentColor", with: hex).utf8))
        }
        if made == nil { failed.insert(name) }
        cache[key] = .some(made)
        return made
    }

    private static func raster(_ data: Data) -> NSImage? {
        guard let source = NSImage(data: data), source.size.width > 0, source.size.height > 0 else { return nil }
        let px = Int(side * 2)
        guard let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: px, pixelsHigh: px, bitsPerSample: 8,
                                         samplesPerPixel: 4, hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB,
                                         bytesPerRow: 0, bitsPerPixel: 0),
              let context = NSGraphicsContext(bitmapImageRep: rep) else { return nil }
        NSGraphicsContext.saveGraphicsState()
        NSGraphicsContext.current = context
        // Keep the shape of a picture that is not square.
        let fit = CGFloat(px) / max(source.size.width, source.size.height)
        let w = source.size.width * fit, h = source.size.height * fit
        source.draw(in: NSRect(x: (CGFloat(px) - w) / 2, y: (CGFloat(px) - h) / 2, width: w, height: h))
        context.flushGraphics()
        NSGraphicsContext.restoreGraphicsState()
        guard coverage(rep) > 0.08 else { return nil }
        let image = NSImage(size: NSSize(width: side, height: side))
        image.addRepresentation(rep)
        return image
    }

    /// Share of visible pixels: macOS draws some SVGs as a dot, which must count as no icon.
    private static func coverage(_ rep: NSBitmapImageRep) -> Double {
        var seen = 0
        for y in 0..<rep.pixelsHigh {
            for x in 0..<rep.pixelsWide where (rep.colorAt(x: x, y: y)?.alphaComponent ?? 0) > 0.2 { seen += 1 }
        }
        return Double(seen) / Double(rep.pixelsHigh * rep.pixelsWide)
    }
}
