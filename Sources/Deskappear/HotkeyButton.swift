import AppKit
import DesktopCore

/// Shows the hotkey. Click it, then press the new keys. Esc cancels and Delete removes the hotkey.
final class HotkeyButton: NSButton {
    private let hotkeys: HotkeyMonitor
    private var recorder: Any?

    init(hotkeys: HotkeyMonitor) {
        self.hotkeys = hotkeys
        super.init(frame: .zero)
        bezelStyle = .push
        controlSize = .small
        font = .systemFont(ofSize: NSFont.smallSystemFontSize)
        target = self
        action = #selector(toggleRecording)
        toolTip = "Hides and shows your icons from any app"
        showHotkey()
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("not used") }

    @objc private func toggleRecording() {
        recorder == nil ? record() : stop()
    }

    private func record() {
        hotkeys.pause()
        title = hotkeys.hotkey == nil ? "Press keys…" : "Press keys, or ⌫ to remove"
        recorder = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { [weak self] event in
            guard let self else { return event }
            take(event)
            return nil
        }
        NotificationCenter.default.addObserver(
            self, selector: #selector(stop), name: NSWindow.didResignKeyNotification, object: window)
    }

    /// Ends recording and shows the hotkey in use. Safe to call at any time.
    @objc func stop() {
        if let recorder { NSEvent.removeMonitor(recorder) }
        recorder = nil
        NotificationCenter.default.removeObserver(self)
        hotkeys.resume()
        showHotkey()
    }

    private func take(_ event: NSEvent) {
        let pairs: [(NSEvent.ModifierFlags, Hotkey.Modifiers)] = [
            (.control, .control), (.option, .option), (.shift, .shift), (.command, .command),
        ]
        let modifiers = pairs.filter { event.modifierFlags.contains($0.0) }.reduce(into: Hotkey.Modifiers()) { $0.insert($1.1) }
        let code = Int(event.keyCode)
        if modifiers.isEmpty, code == 53 { return stop() }  // Esc
        if modifiers.isEmpty, code == 51 || code == 117 {  // Delete
            _ = hotkeys.set(nil)
            return stop()
        }

        let key = Hotkey.name(ofKey: code) ?? event.characters(byApplyingModifiers: [])?.uppercased() ?? ""
        let hotkey = Hotkey(keyCode: code, modifiers: modifiers, key: key)
        guard hotkey.isSafe, !key.isEmpty else {
            title = "Use two of ⌃ ⌥ ⇧ ⌘ and a key"
            return
        }
        guard hotkeys.set(hotkey) else {
            hotkeys.pause()
            title = "\(hotkey.label) is taken, try another"
            return
        }
        stop()
    }

    private func showHotkey() {
        title = hotkeys.hotkey?.label ?? "Set hotkey"
        setAccessibilityLabel(hotkeys.hotkey.map { "Hotkey, \($0.label)" } ?? "Set hotkey")
    }
}
