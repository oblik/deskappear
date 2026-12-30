import AppKit
import DesktopCore

/// Runs invisibly. Opening the app again shows its settings window and Dock icon.
final class AppDelegate: NSObject, NSApplicationDelegate {
    private let icons = DesktopIcons()
    private let clicks = ClickMonitor()
    private let hotkeys = HotkeyMonitor()
    private var looks = LookRotation(count: Look.sheets.count)
    private lazy var settings: SettingsWindow = SettingsWindow(
        hotkeys: hotkeys,
        updater: { [unowned self] in updater },
        iconsVisible: { [icons] in icons.settings.iconsVisible },
        lookIndex: { [weak self] in self?.looks.index ?? 0 },
        onToggle: { [weak self] in self?.toggle() }
    )
    private lazy var updater: Updater = Updater(isBusy: { [unowned self] in settings.isOpen })
    private var openedByLink = false
    private lazy var cover = WallpaperCover(
        isHidden: { [icons] in !icons.settings.iconsVisible },
        onTripleClick: { [weak self] in self?.toggle() }
    )

    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.mainMenu = makeMenu()
        cover.refresh()
        clicks.start { [weak self] in self?.toggle() }
        hotkeys.start { [weak self] in self?.toggle() }
        updater.start()

        // Introduce the app once; after that, start silently.
        let key = "hasShownSettings"
        if !openedByLink, !UserDefaults.standard.bool(forKey: key) {
            UserDefaults.standard.set(true, forKey: key)
            settings.show()
        }
    }

    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows: Bool) -> Bool {
        settings.show()
        return false
    }

    /// Handles deskappear://toggle, for Raycast, Shortcuts and similar.
    func application(_ application: NSApplication, open urls: [URL]) {
        openedByLink = true
        guard urls.contains(where: { $0.host() == "toggle" }) else { return }
        toggle()
        // Opening a link activates the app; hand focus straight back.
        if !settings.isOpen { NSApp.hide(nil) }
    }

    /// Seen only while the settings window is open; gives the usual ⌘W, ⌘H and ⌘Q.
    private func makeMenu() -> NSMenu {
        let name = Bundle.main.object(forInfoDictionaryKey: "CFBundleName") as? String ?? "Deskappear"
        let appMenu = NSMenu()
        appMenu.addItem(withTitle: "About \(name)", action: #selector(NSApplication.orderFrontStandardAboutPanel(_:)), keyEquivalent: "")
        appMenu.addItem(.separator())
        appMenu.addItem(withTitle: "Hide \(name)", action: #selector(NSApplication.hide), keyEquivalent: "h")
        appMenu.addItem(withTitle: "Close Window", action: #selector(NSWindow.performClose), keyEquivalent: "w")
        appMenu.addItem(.separator())
        appMenu.addItem(withTitle: "Quit \(name)", action: #selector(SettingsWindow.askToClose), keyEquivalent: "q").target = settings
        let menu = NSMenu()
        let item = NSMenuItem()
        item.submenu = appMenu
        menu.addItem(item)
        return menu
    }

    private func toggle() {
        icons.toggle()
        looks.didToggle(iconsVisible: icons.settings.iconsVisible)
        cover.refresh()
        settings.update()
    }
}

let app = NSApplication.shared
let delegate = AppDelegate()
app.delegate = delegate
app.setActivationPolicy(.accessory)
app.run()
