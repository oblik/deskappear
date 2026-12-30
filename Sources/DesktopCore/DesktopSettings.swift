/// The two macOS settings that decide whether desktop icons are on screen.
public struct DesktopSettings: Equatable, Sendable {
    /// Finder's `CreateDesktop`. When false, Finder draws no desktop at all.
    /// Finder only reads it at launch. The old version of this app toggled it.
    public var finderDrawsDesktop: Bool
    /// WindowManager's `StandardHideDesktopIcons`, the switch behind
    /// System Settings > Desktop & Dock > Show Items > On Desktop.
    public var itemsHidden: Bool

    public init(finderDrawsDesktop: Bool, itemsHidden: Bool) {
        self.finderDrawsDesktop = finderDrawsDesktop
        self.itemsHidden = itemsHidden
    }

    public var iconsVisible: Bool { finderDrawsDesktop && !itemsHidden }

    /// Settings after a toggle. Hiding never touches Finder's own setting, so
    /// Finder needs a relaunch only when recovering from `CreateDesktop = false`.
    public func toggled() -> DesktopSettings {
        iconsVisible
            ? DesktopSettings(finderDrawsDesktop: true, itemsHidden: true)
            : DesktopSettings(finderDrawsDesktop: true, itemsHidden: false)
    }
}
