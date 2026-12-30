/// Which of the icon's looks is on duty.
///
/// The next look takes over as desktop icons come back: the old character has just
/// ducked out of sight, so a new one can pop up in its place. Kept in memory only.
public struct LookRotation: Equatable, Sendable {
    public private(set) var index = 0
    public let count: Int

    public init(count: Int) {
        self.count = max(1, count)
    }

    public mutating func didToggle(iconsVisible: Bool) {
        if iconsVisible { index = (index + 1) % count }
    }
}
