import Carbon.HIToolbox
import DesktopCore
import Foundation

/// Holds the one optional hotkey. macOS reports only that exact combination,
/// so no other typing is seen and no permission is needed.
final class HotkeyMonitor {
    private static let key = "hotkey"
    private var registration: EventHotKeyRef?
    private var handler: EventHandlerRef?
    private var onPress: () -> Void = {}

    private(set) var hotkey = UserDefaults.standard.dictionary(forKey: key).flatMap(Hotkey.init(stored:))

    func start(onPress: @escaping () -> Void) {
        self.onPress = onPress
        resume()
    }

    /// Returns whether macOS accepted it. `nil` removes the hotkey.
    func set(_ new: Hotkey?) -> Bool {
        pause()
        let old = hotkey
        hotkey = new
        guard resume() else {
            hotkey = old
            resume()
            return false
        }
        UserDefaults.standard.set(new?.stored, forKey: Self.key)
        return true
    }

    /// Lets the current combination through, so it can be recorded again.
    func pause() {
        if let registration { UnregisterEventHotKey(registration) }
        registration = nil
    }

    @discardableResult
    func resume() -> Bool {
        guard registration == nil, let hotkey else { return true }
        installHandler()
        let flags: [(Hotkey.Modifiers, Int)] = [
            (.control, controlKey), (.option, optionKey), (.shift, shiftKey), (.command, cmdKey),
        ]
        let modifiers = flags.filter { hotkey.modifiers.contains($0.0) }.reduce(0) { $0 | $1.1 }
        let id = EventHotKeyID(signature: 0x4453_4B50, id: 1)  // "DSKP"
        return RegisterEventHotKey(
            UInt32(hotkey.keyCode), UInt32(modifiers), id, GetEventDispatcherTarget(), 0, &registration) == noErr
    }

    /// Installed with the first hotkey. This object lives as long as the app.
    private func installHandler() {
        guard handler == nil else { return }
        var pressed = EventTypeSpec(eventClass: OSType(kEventClassKeyboard), eventKind: UInt32(kEventHotKeyPressed))
        InstallEventHandler(GetEventDispatcherTarget(), { _, _, monitor in
            guard let monitor else { return OSStatus(eventNotHandledErr) }
            let address = UInt(bitPattern: monitor)
            MainActor.assumeIsolated {
                guard let monitor = UnsafeRawPointer(bitPattern: address) else { return }
                Unmanaged<HotkeyMonitor>.fromOpaque(monitor).takeUnretainedValue().onPress()
            }
            return noErr
        }, 1, &pressed, Unmanaged.passUnretained(self).toOpaque(), &handler)
    }
}
