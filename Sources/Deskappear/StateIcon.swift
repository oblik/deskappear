import AppKit

/// The app's icon as a button, showing whether desktop icons are visible or hidden.
///
/// While it is on screen, the Dock icon shows the same picture. Holds one look at a time.
final class StateIcon: NSButton {
    static let side: CGFloat = 136

    private var look: Look?
    private var lookIndex: Int?
    private var iconsVisible: Bool?
    /// Where the character is now: 0 is peeking, 1 is ducked.
    private var progress: CGFloat = 0
    private var animation: Task<Void, Never>?

    init(target: AnyObject, action: Selector) {
        super.init(frame: .zero)
        self.target = target
        self.action = action
        isBordered = false
        imagePosition = .imageOnly
        (cell as? NSButtonCell)?.highlightsBy = []
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("not used") }

    /// Responds to the first click even when another app is active.
    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }

    /// Jumps to the state when first shown, and animates changes after that.
    func setIconsVisible(_ visible: Bool, look index: Int) {
        guard visible != iconsVisible || index != lookIndex else { return }
        let isFirst = iconsVisible == nil
        iconsVisible = visible
        toolTip = visible ? "Hide desktop icons" : "Show desktop icons"
        setAccessibilityLabel(toolTip)

        animation?.cancel()
        let isNewLook = index != lookIndex
        let oldPicture = isNewLook ? look?.picture(progress: progress) : nil
        if isNewLook {
            look = Look(index: index)
            lookIndex = index
        }

        let target: CGFloat = visible ? 0 : 1
        guard !isFirst, look != nil, !NSWorkspace.shared.accessibilityDisplayShouldReduceMotion else {
            progress = target
            showProgress()
            return
        }
        animation = Task { [weak self] in
            if let oldPicture { await self?.fade(from: oldPicture) }
            await self?.move(to: target)
        }
    }

    /// Stops animating and gives the Dock its normal icon back.
    func finish() {
        animation?.cancel()
        NSApp.applicationIconImage = nil
    }

    /// Softens the change of backdrop between two looks.
    private func fade(from old: CGImage) async {
        guard let new = look?.picture(progress: progress) else { return }
        for step in 1...4 where !Task.isCancelled {
            if let picture = Look.blend(old, new, amount: CGFloat(step) / 5) { show(picture) }
            await nextFrame()
        }
    }

    /// Continues from wherever an interrupted animation left the character.
    private func move(to target: CGFloat) async {
        while progress != target, !Task.isCancelled {
            let step: CGFloat = 1 / 15
            progress = target > progress ? min(target, progress + step) : max(target, progress - step)
            showProgress()
            await nextFrame()
        }
    }

    private func nextFrame() async {
        try? await Task.sleep(for: .milliseconds(33))
    }

    private func showProgress() {
        if let picture = look?.picture(progress: progress) {
            show(picture)
        } else {  // the artwork is missing
            alphaValue = 1 - 0.65 * progress
            image = NSWorkspace.shared.icon(forFile: Bundle.main.bundlePath)
            image?.size = NSSize(width: Self.side, height: Self.side)
        }
    }

    private func show(_ picture: CGImage) {
        let icon = NSImage(cgImage: picture, size: NSSize(width: Self.side, height: Self.side))
        image = icon
        NSApp.applicationIconImage = icon
    }
}
