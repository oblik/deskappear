import AppKit
import ImageIO

/// Copies of the wallpaper placed just above the desktop icons while they are hidden.
///
/// Needed because Show Desktop (hot corner, F11, trackpad) draws the icons even when
/// macOS is set to hide them. The covers also take clicks, so nobody opens a file
/// they can't see. While icons are visible there are no covers, timers or images.
final class WallpaperCover {
    private var panels: [NSPanel] = []
    private var shown: [Wallpaper] = []
    private var timer: Timer?
    private let onTripleClick: () -> Void
    /// Whether icons should be hidden right now, including changes made in System Settings.
    private let isHidden: () -> Bool

    init(isHidden: @escaping () -> Bool, onTripleClick: @escaping () -> Void) {
        self.isHidden = isHidden
        self.onTripleClick = onTripleClick
        NSWorkspace.shared.notificationCenter.addObserver(
            self, selector: #selector(refresh), name: NSWorkspace.activeSpaceDidChangeNotification, object: nil)
        NotificationCenter.default.addObserver(
            self, selector: #selector(refresh), name: NSApplication.didChangeScreenParametersNotification, object: nil)
    }

    /// Shows, updates or removes the covers to match the current settings and wallpaper.
    @objc func refresh() {
        let hidden = isHidden()
        updateTimer(running: hidden)
        let wanted = hidden ? NSScreen.screens.compactMap(Wallpaper.init(screen:)) : []
        guard wanted != shown else { return }
        let new = wanted.compactMap(makePanel)
        new.forEach { $0.orderFrontRegardless() }
        panels.forEach { $0.close() }
        panels = new
        shown = wanted
    }

    /// While hidden, notices a new wallpaper or a change made in System Settings.
    /// macOS has no public notification for either.
    private func updateTimer(running: Bool) {
        guard running != (timer != nil) else { return }
        timer?.invalidate()
        timer = nil
        guard running else { return }
        let timer = Timer(timeInterval: 5, target: self, selector: #selector(refresh), userInfo: nil, repeats: true)
        timer.tolerance = 2
        RunLoop.main.add(timer, forMode: .common)
        self.timer = timer
    }

    private func makePanel(_ wallpaper: Wallpaper) -> NSPanel? {
        guard let image = wallpaper.loadImage() else { return nil }
        let panel = NSPanel(
            contentRect: wallpaper.frame, styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: false)
        panel.isReleasedWhenClosed = false
        panel.hidesOnDeactivate = false
        panel.canHide = false
        panel.hasShadow = false
        panel.animationBehavior = .none
        panel.backgroundColor = wallpaper.fillColor
        panel.level = NSWindow.Level(rawValue: Int(CGWindowLevelForKey(.desktopIconWindow)) + 1)
        // `.stationary` keeps it in place when Show Desktop pushes windows aside.
        panel.collectionBehavior = [.canJoinAllSpaces, .stationary, .ignoresCycle, .fullScreenNone]
        let view = CoverView(frame: NSRect(origin: .zero, size: wallpaper.frame.size))
        view.onTripleClick = onTripleClick
        view.wantsLayer = true
        view.layer?.contents = image
        view.layer?.contentsGravity = wallpaper.gravity
        view.layer?.contentsScale = wallpaper.scale
        view.layer?.masksToBounds = true
        panel.contentView = view
        panel.setFrame(wallpaper.frame, display: true)
        return panel
    }
}

/// A screen's wallpaper picture and how it is fitted. Equatable to detect changes.
private struct Wallpaper: Equatable {
    let frame: NSRect
    let scale: CGFloat
    let url: URL
    let modified: Date?
    let gravity: CALayerContentsGravity
    let fillColor: NSColor

    init?(screen: NSScreen) {
        let workspace = NSWorkspace.shared
        guard let url = workspace.desktopImageURL(for: screen) else { return nil }
        let options = workspace.desktopImageOptions(for: screen) ?? [:]
        let scaling = (options[.imageScaling] as? NSNumber).flatMap { NSImageScaling(rawValue: $0.uintValue) }
        let clips = (options[.allowClipping] as? NSNumber)?.boolValue ?? true
        frame = screen.frame
        scale = screen.backingScaleFactor
        self.url = url
        modified = (try? FileManager.default.attributesOfItem(atPath: url.path))?[.modificationDate] as? Date
        gravity = switch scaling {
        case .scaleAxesIndependently: .resize
        case .scaleNone: .center
        default: clips ? .resizeAspectFill : .resizeAspect
        }
        fillColor = options[.fillColor] as? NSColor ?? .black
    }

    /// Nil for videos and for pictures that change through the day: a wrong
    /// wallpaper would look worse than icons showing during Show Desktop.
    func loadImage() -> CGImage? {
        guard let source = CGImageSourceCreateWithURL(url as CFURL, nil), CGImageSourceGetCount(source) == 1 else {
            logger.notice("No still wallpaper to copy; icons will show during Show Desktop")
            return nil
        }
        // Decode no more pixels than the screen can show; photos can be far larger.
        let info = CGImageSourceCopyPropertiesAtIndex(source, 0, nil) as? [CFString: Any]
        let width = info?[kCGImagePropertyPixelWidth] as? CGFloat ?? 0
        let height = info?[kCGImagePropertyPixelHeight] as? CGFloat ?? 0
        guard width > 0, height > 0 else { return nil }
        let fill = max(frame.width * scale / width, frame.height * scale / height)
        return CGImageSourceCreateThumbnailAtIndex(source, 0, [
            kCGImageSourceCreateThumbnailFromImageAlways: true,
            kCGImageSourceCreateThumbnailWithTransform: true,
            kCGImageSourceShouldCacheImmediately: true,
            kCGImageSourceThumbnailMaxPixelSize: (max(width, height) * min(1, fill)).rounded(.up),
        ] as CFDictionary)
    }
}

private final class CoverView: NSView {
    var onTripleClick: (() -> Void)?

    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }

    override func mouseDown(with event: NSEvent) {
        let modifiers: NSEvent.ModifierFlags = [.command, .control, .option, .shift]
        if event.clickCount == 3, event.modifierFlags.isDisjoint(with: modifiers) { onTripleClick?() }
    }
}
