import AppKit
import ServiceManagement

/// The app's only visible interface. Built when shown and released when closed.
final class SettingsWindow: NSObject, NSWindowDelegate {
    private var window: NSWindow?
    private weak var toggleButton: NSButton?
    private weak var stateIcon: StateIcon?
    private weak var hotkeyButton: HotkeyButton?
    private let hotkeys: HotkeyMonitor
    private let updater: () -> Updater
    private let iconsVisible: () -> Bool
    private let lookIndex: () -> Int
    private let onToggle: () -> Void

    var isOpen: Bool { window != nil }

    init(
        hotkeys: HotkeyMonitor, updater: @escaping () -> Updater, iconsVisible: @escaping () -> Bool, lookIndex: @escaping () -> Int,
        onToggle: @escaping () -> Void
    ) {
        self.hotkeys = hotkeys
        self.updater = updater
        self.iconsVisible = iconsVisible
        self.lookIndex = lookIndex
        self.onToggle = onToggle
    }

    func show() {
        let window = self.window ?? makeWindow()
        self.window = window
        NSApp.setActivationPolicy(.regular)  // in the Dock only while this window is open
        update()
        NSApp.activate()
        window.makeKeyAndOrderFront(nil)
        window.makeFirstResponder(nil)  // no focus ring until Tab is pressed
    }

    /// Keeps the picture and the main button in step with the desktop.
    func update() {
        let visible = iconsVisible()
        toggleButton?.title = visible ? "Hide icons" : "Show icons"
        stateIcon?.setIconsVisible(visible, look: lookIndex())
    }

    func windowDidBecomeKey(_ notification: Notification) { update() }

    func windowWillClose(_ notification: Notification) {
        stateIcon?.finish()
        hotkeyButton?.stop()
        window = nil
        NSApp.setActivationPolicy(.accessory)
    }

    /// Reads top to bottom by importance: what it is, the one thing it does,
    /// the settings, then the small print.
    private func makeWindow() -> NSWindow {
        let width: CGFloat = 264

        let icon = StateIcon(target: self, action: #selector(toggleIcons))
        stateIcon = icon

        let title = NSTextField(labelWithString: appName)
        title.font = .systemFont(ofSize: 30, weight: .bold)
        let help = NSTextField(labelWithString: "Triple-click your desktop")
        help.font = .systemFont(ofSize: 15)
        help.textColor = .secondaryLabelColor

        let toggle = NSButton(title: "Hide icons", target: self, action: #selector(toggleIcons))
        if #available(macOS 26, *) { toggle.controlSize = .extraLarge } else { toggle.controlSize = .large }
        toggle.keyEquivalent = "\r"  // Return presses it, and it gets the accent color
        toggle.widthAnchor.constraint(equalToConstant: width).isActive = true
        toggleButton = toggle

        let login = NSSwitch()
        login.controlSize = .small
        login.target = self
        login.action = #selector(toggleLogin)
        login.state = SMAppService.mainApp.status == .enabled ? .on : .off
        login.setAccessibilityLabel("Open at login")
        let row = NSStackView(views: [NSTextField(labelWithString: "Open at login"), NSView(), login])
        row.widthAnchor.constraint(equalToConstant: width).isActive = true

        let hotkey = HotkeyButton(hotkeys: hotkeys)
        hotkeyButton = hotkey
        let hotkeyRow = NSStackView(views: [NSTextField(labelWithString: "Hotkey"), NSView(), hotkey])
        hotkeyRow.widthAnchor.constraint(equalToConstant: width).isActive = true

        let privacy = NSTextField(labelWithString: "No funny business.\nNo tracking, no data collected.")
        privacy.maximumNumberOfLines = 2
        privacy.font = .systemFont(ofSize: 11)
        privacy.textColor = .secondaryLabelColor
        let about = NSStackView(views: [privacy, NSView(), OblikBadge()])
        about.widthAnchor.constraint(equalToConstant: width).isActive = true

        let updateRow = makeUpdateRow()
        updateRow.widthAnchor.constraint(equalToConstant: width).isActive = true

        let line = NSBox()
        line.boxType = .separator
        line.widthAnchor.constraint(equalToConstant: width).isActive = true

        let stack = NSStackView(views: [icon, title, help, toggle, row, updateRow, hotkeyRow, line, about])
        stack.orientation = .vertical
        stack.spacing = 14
        stack.setCustomSpacing(12, after: icon)
        stack.setCustomSpacing(4, after: title)
        stack.setCustomSpacing(24, after: help)
        stack.setCustomSpacing(22, after: toggle)
        stack.translatesAutoresizingMaskIntoConstraints = false

        let content = NSView()
        content.addSubview(stack)
        NSLayoutConstraint.activate([
            stack.topAnchor.constraint(equalTo: content.topAnchor, constant: 36),
            stack.bottomAnchor.constraint(equalTo: content.bottomAnchor, constant: -20),
            stack.leadingAnchor.constraint(equalTo: content.leadingAnchor, constant: 36),
            stack.trailingAnchor.constraint(equalTo: content.trailingAnchor, constant: -36),
        ])

        let window = ClosableWindow(
            contentRect: NSRect(origin: .zero, size: content.fittingSize),
            styleMask: [.titled, .closable, .fullSizeContentView], backing: .buffered, defer: false)
        window.title = appName
        window.titleVisibility = .hidden
        window.titlebarAppearsTransparent = true
        window.isMovableByWindowBackground = true
        window.contentView = content
        window.isReleasedWhenClosed = false
        window.delegate = self
        window.center()
        return window
    }

    /// Normally a switch. If a new version couldn't install itself, a way to get it by hand.
    private func makeUpdateRow() -> NSStackView {
        if let version = updater().manualVersion {
            let get = NSButton(title: "Download", target: self, action: #selector(openDownload))
            get.controlSize = .small
            return NSStackView(views: [NSTextField(labelWithString: "Version \(version) is out"), NSView(), get])
        }
        let updates = NSSwitch()
        updates.controlSize = .small
        updates.target = self
        updates.action = #selector(toggleUpdates)
        updates.state = updater().isOn ? .on : .off
        updates.toolTip = "Looks for a new version once a day. Sends nothing about you."
        updates.setAccessibilityLabel("Update automatically")
        return NSStackView(views: [NSTextField(labelWithString: "Update automatically"), NSView(), updates])
    }

    private var appName: String {
        Bundle.main.object(forInfoDictionaryKey: "CFBundleName") as? String ?? "Deskappear"
    }

    /// Runs for the red button, ⌘W and Esc.
    func windowShouldClose(_ sender: NSWindow) -> Bool {
        askToClose()
        return false
    }

    /// Closing and quitting are easy to mix up, so every way out offers both.
    @objc func askToClose() {
        guard let window, window.attachedSheet == nil else { return }
        hotkeyButton?.stop()
        let alert = NSAlert()
        alert.messageText = "Close \(appName)?"
        let stops = hotkeys.hotkey == nil ? "triple-click stops" : "triple-click and your hotkey stop"
        alert.informativeText = "It can keep working in the background, with no icon. If you quit, \(stops) until you open it again."
            + (iconsVisible() ? "" : " Your icons stay hidden.")
        alert.addButton(withTitle: "Close but keep running")
        alert.addButton(withTitle: "Quit completely")
        alert.beginSheetModal(for: window) { response in
            if response == .alertFirstButtonReturn {
                window.close()
            } else if response == .alertSecondButtonReturn {
                NSApp.terminate(nil)
            }
        }
    }

    @objc private func toggleIcons() { onToggle() }

    @objc private func toggleUpdates(_ sender: NSSwitch) { updater().isOn = sender.state == .on }

    @objc private func openDownload() {
        if let url = URL(string: "https://deskappear.com/") { NSWorkspace.shared.open(url) }
    }

    @objc private func toggleLogin(_ sender: NSSwitch) {
        do {
            if sender.state == .on {
                try SMAppService.mainApp.register()
            } else {
                try SMAppService.mainApp.unregister()
            }
        } catch {
            NSAlert(error: error).runModal()
        }
        sender.state = SMAppService.mainApp.status == .enabled ? .on : .off
    }
}

/// Treats Esc like the red button.
private final class ClosableWindow: NSWindow {
    override func cancelOperation(_ sender: Any?) { performClose(sender) }
}
