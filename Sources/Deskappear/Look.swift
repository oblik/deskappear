import AppKit

/// One of the icon's characters, drawn at any moment of its duck behind the hills.
///
/// Each look is one sheet, `look-NAME.webp`, holding four square cells from top to
/// bottom: backdrop, folder, hills, hands. `look-current` comes first, then the rest
/// in alphabetical order. A sheet is read only when its look is loaded.
struct Look {
    static let sheets: [URL] = (Bundle.main.urls(forResourcesWithExtension: "webp", subdirectory: nil) ?? [])
        .filter { $0.lastPathComponent.hasPrefix("look-") }
        .sorted { order($0) < order($1) }

    private static func order(_ url: URL) -> (Int, String) {
        let name = url.deletingPathExtension().lastPathComponent
        return (name == "look-current" ? 0 : 1, name)
    }

    private let cells: [CGImage]

    init?(index: Int) {
        guard Self.sheets.indices.contains(index),
              let source = CGImageSourceCreateWithURL(Self.sheets[index] as CFURL, nil),
              let sheet = CGImageSourceCreateImageAtIndex(source, 0, nil) else { return nil }
        let side = sheet.width
        cells = (0..<4).compactMap {
            sheet.cropping(to: CGRect(x: 0, y: $0 * side, width: side, height: side))
        }
        guard cells.count == 4, cells.allSatisfy({ $0.height == side }) else { return nil }
    }

    /// Runs from 0, peeking over the hills, to 1, ducked behind them.
    ///
    /// Drawn right away instead of when AppKit asks, so it never runs off the main thread.
    func picture(progress: CGFloat) -> CGImage? {
        let side = CGFloat(cells[0].width)
        return Self.draw(side: cells[0].width) { context, rect in
            context.draw(cells[0], in: rect)

            // The clip hides the part of the folder that would stick out below the hills.
            context.saveGState()
            context.clip(to: CGRect(x: 0, y: side * 0.126, width: side, height: side))
            context.draw(cells[1], in: rect.offsetBy(dx: 0, dy: -side * 0.32 * Self.drop(progress)))
            context.restoreGState()

            context.draw(cells[2], in: rect)
            context.setAlpha(max(0, 1 - progress * 5))
            context.draw(cells[3], in: rect)
        }
    }

    /// A picture partway from one look to another. All looks share the same outline.
    static func blend(_ old: CGImage, _ new: CGImage, amount: CGFloat) -> CGImage? {
        draw(side: new.width) { context, rect in
            context.setBlendMode(.plusLighter)
            context.setAlpha(1 - amount)
            context.draw(old, in: rect)
            context.setAlpha(amount)
            context.draw(new, in: rect)
        }
    }

    private static func draw(side: Int, _ content: (CGContext, CGRect) -> Void) -> CGImage? {
        guard let space = CGColorSpace(name: CGColorSpace.sRGB),
              let context = CGContext(data: nil, width: side, height: side, bitsPerComponent: 8, bytesPerRow: 0,
                                      space: space, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)
        else { return nil }
        content(context, CGRect(x: 0, y: 0, width: side, height: side))
        return context.makeImage()
    }

    /// A small hop, then a duck that dips slightly too far and settles.
    private static func drop(_ t: CGFloat) -> CGFloat {
        if t < 0.5 { return 4 * t * t * (4.6 * t - 1.3) / 2 }
        let u = 2 * t - 2
        return (u * u * (1.6 * u + 0.6) + 2) / 2
    }
}
