import AppKit

/// The website's "by Oblik" badge: a hairline pill holding a filled one, which grows to
/// fill the whole badge under the pointer. Opens the website in the browser.
final class OblikBadge: NSButton {
    /// The tags only tell the website that a visit came from this badge. The app itself sends nothing.
    private static let link = "https://deskappear.com/?utm_source=deskappear&utm_medium=app&utm_campaign=badge"

    // Proportions from the website, where everything follows from the height.
    private static let height: CGFloat = 28
    private static let gap: CGFloat = 3
    private static let radius: CGFloat = 6
    private static let split = height * 1.09
    private static let logoX = height * 1.36
    private static let letter = height * 0.243  // the height of the logo's "o"
    private static let logoWidth = letter * 341 / 76.8
    private static let width = logoX + logoWidth + height * 0.37

    private let logo = Bundle.main.image(forResource: "oblik")

    /// How far the filled pill has grown: 0 is at rest, 1 fills the badge.
    @objc private dynamic var fill: CGFloat = 0 {
        didSet { needsDisplay = true }
    }

    init() {
        super.init(frame: .zero)
        target = self
        action = #selector(openWebsite)
        isBordered = false
        title = ""
        toolTip = "Visit deskappear.com"
        setAccessibilityLabel("by Oblik, visit deskappear.com")
        widthAnchor.constraint(equalToConstant: Self.width).isActive = true
        heightAnchor.constraint(equalToConstant: Self.height).isActive = true
        addTrackingArea(NSTrackingArea(rect: .zero, options: [.mouseEnteredAndExited, .activeAlways, .inVisibleRect], owner: self))
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("not used") }

    override class func defaultAnimation(forKey key: NSAnimatablePropertyKey) -> Any? {
        key == "fill" ? CABasicAnimation() : super.defaultAnimation(forKey: key)
    }

    override func mouseEntered(with event: NSEvent) { animateFill(to: 1) }
    override func mouseExited(with event: NSEvent) { animateFill(to: 0) }
    override func resetCursorRects() { addCursorRect(bounds, cursor: .pointingHand) }

    private func animateFill(to value: CGFloat) {
        NSAnimationContext.runAnimationGroup { context in
            context.duration = NSWorkspace.shared.accessibilityDisplayShouldReduceMotion ? 0 : 0.32
            context.timingFunction = CAMediaTimingFunction(controlPoints: 0.23, 1, 0.32, 1)
            animator().fill = value
        }
    }

    override func draw(_ dirtyRect: NSRect) {
        let isDark = effectiveAppearance.bestMatch(from: [.aqua, .darkAqua]) == .darkAqua
        let ink = NSColor(white: isDark ? 0.98 : 0.04, alpha: 1)
        let paper = NSColor(white: isDark ? 0.04 : 1, alpha: 1)
        let middle = bounds.midY

        let outline = NSBezierPath(
            roundedRect: bounds.insetBy(dx: 0.5, dy: 0.5),
            xRadius: Self.radius + Self.gap - 0.5, yRadius: Self.radius + Self.gap - 0.5)
        NSColor.separatorColor.setStroke()
        outline.stroke()

        let left = Self.split + (Self.gap - Self.split) * fill
        ink.setFill()
        NSBezierPath(
            roundedRect: NSRect(x: left, y: Self.gap, width: bounds.width - Self.gap - left, height: bounds.height - 2 * Self.gap),
            xRadius: Self.radius, yRadius: Self.radius).fill()

        // "by" and the logo's "o" are both centered on the middle of the badge.
        let font = NSFont.systemFont(ofSize: Self.height * 0.385, weight: .medium)
        let color = NSColor.secondaryLabelColor.blended(withFraction: fill, of: paper) ?? paper
        let by = NSAttributedString(string: "by", attributes: [.font: font, .foregroundColor: color])
        let up: CGFloat = isFlipped ? -1 : 1
        let baseline = middle - up * font.xHeight / 2
        by.draw(with: NSRect(x: Self.height * 0.36, y: baseline, width: 40, height: 0), options: [])

        let unit = Self.letter / 76.8
        let logoHeight = 130 * unit
        let bottom = middle - up * (Self.letter / 2 + 15.2 * unit)
        let place = NSRect(x: Self.logoX, y: isFlipped ? bottom - logoHeight : bottom, width: Self.logoWidth, height: logoHeight)
        logo.map { Self.tinted($0, paper) }?.draw(
            in: place, from: .zero, operation: .sourceOver, fraction: 1, respectFlipped: true, hints: nil)
    }

    private static func tinted(_ logo: NSImage, _ color: NSColor) -> NSImage {
        NSImage(size: logo.size, flipped: false) { rect in
            logo.draw(in: rect)
            color.set()
            rect.fill(using: .sourceAtop)
            return true
        }
    }

    @objc private func openWebsite() {
        if let url = URL(string: Self.link) { NSWorkspace.shared.open(url) }
    }
}
