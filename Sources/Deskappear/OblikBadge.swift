import AppKit

/// "by Oblik", the small signature at the bottom of the window. Opens the website in the browser.
final class OblikBadge: NSButton {
    /// The tags only tell the website that a visit came from this badge. The app itself sends nothing.
    private static let link = "https://deskappear.com/?utm_source=deskappear&utm_medium=app&utm_campaign=badge"

    init() {
        super.init(frame: .zero)
        target = self
        action = #selector(openWebsite)
        isBordered = false
        title = "by"
        font = .systemFont(ofSize: 12, weight: .medium)
        if let logo = Bundle.main.image(forResource: "oblik") {
            logo.size = NSSize(width: 34, height: 13)
            logo.isTemplate = true  // takes the text's color, in light and dark mode
            image = logo
            imagePosition = .imageTrailing
            imageHugsTitle = true
        } else {
            title = "by Oblik"
        }
        contentTintColor = .secondaryLabelColor
        toolTip = "Visit deskappear.com"
        setAccessibilityLabel("by Oblik, visit deskappear.com")
        addTrackingArea(NSTrackingArea(rect: .zero, options: [.mouseEnteredAndExited, .activeAlways, .inVisibleRect], owner: self))
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("not used") }

    override func mouseEntered(with event: NSEvent) { contentTintColor = .labelColor }
    override func mouseExited(with event: NSEvent) { contentTintColor = .secondaryLabelColor }
    override func resetCursorRects() { addCursorRect(bounds, cursor: .pointingHand) }

    @objc private func openWebsite() {
        if let url = URL(string: Self.link) { NSWorkspace.shared.open(url) }
    }
}
