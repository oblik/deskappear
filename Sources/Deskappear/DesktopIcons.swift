import AppKit
import DesktopCore
import os

let logger = Logger(subsystem: Bundle.main.bundleIdentifier ?? "deskappear", category: "desktop")

/// Reads and writes the real macOS settings.
final class DesktopIcons {
    private let finder = "com.apple.finder"
    private let windowManager = "com.apple.WindowManager"

    var settings: DesktopSettings {
        DesktopSettings(
            finderDrawsDesktop: read("CreateDesktop", in: finder) ?? true,
            itemsHidden: read("StandardHideDesktopIcons", in: windowManager) ?? false
        )
    }

    func toggle() {
        let old = settings
        let new = old.toggled()
        if new.itemsHidden != old.itemsHidden {
            write(new.itemsHidden, "StandardHideDesktopIcons", in: windowManager)
        }
        if new.finderDrawsDesktop != old.finderDrawsDesktop {
            write(new.finderDrawsDesktop, "CreateDesktop", in: finder)
            Task { await relaunch(bundleIdentifier: finder) }
        }
    }

    private func read(_ key: String, in domain: String) -> Bool? {
        CFPreferencesAppSynchronize(domain as CFString)
        var exists = DarwinBoolean(false)
        let value = CFPreferencesGetAppBooleanValue(key as CFString, domain as CFString, &exists)
        return exists.boolValue ? value : nil
    }

    private func write(_ value: Bool, _ key: String, in domain: String) {
        CFPreferencesSetAppValue(key as CFString, value as CFBoolean, domain as CFString)
        if !CFPreferencesAppSynchronize(domain as CFString) {
            logger.error("Could not save \(key, privacy: .public)")
        }
    }
}
