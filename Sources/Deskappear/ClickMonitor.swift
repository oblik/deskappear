import AppKit
import DesktopCore

/// Watches clicks in other apps and reports a triple-click on the bare desktop.
/// It only observes; clicks still reach whatever is under the pointer.
final class ClickMonitor {
    private var monitor: Any?

    func start(onTripleClick: @escaping () -> Void) {
        monitor = NSEvent.addGlobalMonitorForEvents(matching: .leftMouseDown) { event in
            guard event.clickCount == 3 else { return }
            let click = DesktopClick(
                clickCount: event.clickCount,
                hasModifiers: !event.modifierFlags.isDisjoint(with: [.command, .control, .option, .shift]),
                windowLayer: Self.windowLayer(at: NSEvent.mouseLocation)
            )
            if click.shouldToggle(desktopLayer: Int(CGWindowLevelForKey(.desktopIconWindow))) {
                onTripleClick()
            }
        }
    }

    /// `windowNumber(at:)` skips click-through overlays, such as the Dock's.
    private static func windowLayer(at point: NSPoint) -> Int? {
        let number = NSWindow.windowNumber(at: point, belowWindowWithWindowNumber: 0)
        guard number > 0,
              let info = CGWindowListCopyWindowInfo(.optionIncludingWindow, CGWindowID(number)) as? [[String: Any]]
        else { return nil }
        return info.first?[kCGWindowLayer as String] as? Int
    }
}
