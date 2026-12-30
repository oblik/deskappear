/// A keyboard shortcut that works in every app.
public struct Hotkey: Equatable, Sendable {
    public struct Modifiers: OptionSet, Sendable {
        public let rawValue: Int
        public init(rawValue: Int) { self.rawValue = rawValue }
        public static let control = Modifiers(rawValue: 1)
        public static let option = Modifiers(rawValue: 2)
        public static let shift = Modifiers(rawValue: 4)
        public static let command = Modifiers(rawValue: 8)
    }

    public let keyCode: Int
    public let modifiers: Modifiers
    /// What the key is called, such as "D" or "F5".
    public let key: String

    public init(keyCode: Int, modifiers: Modifiers, key: String) {
        self.keyCode = keyCode
        self.modifiers = modifiers
        self.key = key
    }

    /// Two modifiers, or a function key. Anything less would take over typing
    /// or everyday shortcuts such as ⌘C in every app.
    public var isSafe: Bool {
        if Self.functionKeys[keyCode] != nil { return true }
        let held = [.control, .option, .shift, .command].filter { modifiers.contains($0) }
        return held.count >= 2
    }

    /// In the order macOS menus use.
    public var label: String {
        let symbols: [(Modifiers, String)] = [(.control, "⌃"), (.option, "⌥"), (.shift, "⇧"), (.command, "⌘")]
        return symbols.filter { modifiers.contains($0.0) }.map(\.1).joined() + key
    }

    /// Names for keys that don't type a visible character.
    public static func name(ofKey code: Int) -> String? {
        functionKeys[code] ?? otherKeys[code]
    }

    private static let functionKeys = [
        122: "F1", 120: "F2", 99: "F3", 118: "F4", 96: "F5", 97: "F6", 98: "F7", 100: "F8", 101: "F9", 109: "F10",
        103: "F11", 111: "F12", 105: "F13", 107: "F14", 113: "F15", 106: "F16", 64: "F17", 79: "F18", 80: "F19",
    ]
    private static let otherKeys = [
        49: "Space", 36: "↩", 48: "⇥", 51: "⌫", 53: "⎋", 117: "⌦", 123: "←", 124: "→", 125: "↓", 126: "↑",
        115: "↖", 119: "↘", 116: "⇞", 121: "⇟", 76: "⌅",
    ]
}

extension Hotkey {
    /// For saving in the app's preferences.
    public var stored: [String: Any] { ["keyCode": keyCode, "modifiers": modifiers.rawValue, "key": key] }

    public init?(stored: [String: Any]) {
        guard let keyCode = stored["keyCode"] as? Int, let modifiers = stored["modifiers"] as? Int,
              let key = stored["key"] as? String else { return nil }
        self.init(keyCode: keyCode, modifiers: Modifiers(rawValue: modifiers), key: key)
        guard isSafe else { return nil }
    }
}
