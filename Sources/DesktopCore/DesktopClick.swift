/// A mouse-down somewhere on screen, reduced to what the toggle decision needs.
public struct DesktopClick: Sendable {
    public var clickCount: Int
    public var hasModifiers: Bool
    /// Layer of the frontmost window under the pointer; nil if unknown.
    public var windowLayer: Int?

    public init(clickCount: Int, hasModifiers: Bool, windowLayer: Int?) {
        self.clickCount = clickCount
        self.hasModifiers = hasModifiers
        self.windowLayer = windowLayer
    }

    /// Exactly the third click, so clicks four and five don't toggle again.
    /// `desktopLayer` is the layer desktop icons live on; the wallpaper is
    /// below it and every ordinary window is above it.
    public func shouldToggle(desktopLayer: Int) -> Bool {
        guard clickCount == 3, !hasModifiers, let windowLayer else { return false }
        return windowLayer <= desktopLayer
    }
}
