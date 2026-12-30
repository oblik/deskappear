import AppKit
import ServiceManagement

/// The app's only visible interface. Built when shown and released when closed.
final class SettingsWindow: NSObject, NSWindowDelegate {
    private var window: NSWindow?
    private weak var toggleButton: NSButton?
    private weak var stateIcon: StateIcon?
    private let iconsVisible: () -> Bool
    private let lookIndex: () -> Int
    private let onToggle: () -> Void

    var isOpen: Bool { window != nil }

    init(iconsVisible: @escaping () -> Bool, lookIndex: @escaping () -> Int, onToggle: @escaping () -> Void) {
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
        window = nil
        NSApp.setActivationPolicy(.accessory)
    }

    /// Reads top to bottom by importance: what it is, the one thing it does,
    /// the one setting and how to stop it, the small print, then the signature.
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

        // Right beside Quit, because quitting is easily mistaken for closing.
        let running = NSTextField(labelWithString: "Keeps running when closed")
        let stops = NSTextField(labelWithString: "With no icon. Quit stops it.")
        stops.font = .systemFont(ofSize: 11)
        stops.textColor = .secondaryLabelColor
        let explanation = NSStackView(views: [running, stops])
        explanation.orientation = .vertical
        explanation.alignment = .leading
        explanation.spacing = 2
        let quit = NSButton(title: "Quit", target: NSApp, action: #selector(NSApplication.terminate))
        quit.controlSize = .small
        let quitRow = NSStackView(views: [explanation, NSView(), quit])
        quitRow.widthAnchor.constraint(equalToConstant: width).isActive = true

        let line = NSBox()
        line.boxType = .separator
        line.widthAnchor.constraint(equalToConstant: width).isActive = true

        let privacy = NSTextField(labelWithString: "No funny business.\nNo tracking, no data collected.")
        privacy.maximumNumberOfLines = 2
        privacy.alignment = .center
        privacy.font = .systemFont(ofSize: 11)
        privacy.textColor = .secondaryLabelColor

        let stack = NSStackView(views: [icon, title, help, toggle, row, quitRow, line, privacy, OblikBadge()])
        stack.orientation = .vertical
        stack.spacing = 14
        stack.setCustomSpacing(12, after: icon)
        stack.setCustomSpacing(4, after: title)
        stack.setCustomSpacing(24, after: help)
        stack.setCustomSpacing(22, after: toggle)
        stack.setCustomSpacing(12, after: privacy)
        stack.translatesAutoresizingMaskIntoConstraints = false

        let content = NSView()
        content.addSubview(stack)
        NSLayoutConstraint.activate([
            stack.topAnchor.constraint(equalTo: content.topAnchor, constant: 36),
            stack.bottomAnchor.constraint(equalTo: content.bottomAnchor, constant: -20),
            stack.leadingAnchor.constraint(equalTo: content.leadingAnchor, constant: 36),
            stack.trailingAnchor.constraint(equalTo: content.trailingAnchor, constant: -36),
        ])

        let window = NSWindow(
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

    private var appName: String {
        Bundle.main.object(forInfoDictionaryKey: "CFBundleName") as? String ?? "Deskappear"
    }

    @objc private func toggleIcons() { onToggle() }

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
