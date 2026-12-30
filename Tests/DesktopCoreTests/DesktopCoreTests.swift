import CryptoKit
import Foundation
import Testing
@testable import DesktopCore

private let desktopLayer = -2147483603

@Suite struct DesktopSettingsTests {
    @Test func `visible only when Finder draws the desktop and items are not hidden`() {
        #expect(DesktopSettings(finderDrawsDesktop: true, itemsHidden: false).iconsVisible)
        #expect(!DesktopSettings(finderDrawsDesktop: true, itemsHidden: true).iconsVisible)
        #expect(!DesktopSettings(finderDrawsDesktop: false, itemsHidden: false).iconsVisible)
        #expect(!DesktopSettings(finderDrawsDesktop: false, itemsHidden: true).iconsVisible)
    }

    @Test(arguments: [true, false], [true, false])
    func `toggling always flips visibility`(draws: Bool, hidden: Bool) {
        let before = DesktopSettings(finderDrawsDesktop: draws, itemsHidden: hidden)
        #expect(before.toggled().iconsVisible == !before.iconsVisible)
    }

    @Test func `toggling never turns off Finder's desktop`() {
        #expect(DesktopSettings(finderDrawsDesktop: true, itemsHidden: false).toggled().finderDrawsDesktop)
    }
}

@Suite struct DesktopClickTests {
    @Test(arguments: [(1, false), (2, false), (3, true), (4, false), (6, false)])
    func `only the third click toggles`(count: Int, expected: Bool) {
        let click = DesktopClick(clickCount: count, hasModifiers: false, windowLayer: desktopLayer)
        #expect(click.shouldToggle(desktopLayer: desktopLayer) == expected)
    }

    @Test func `wallpaper counts as desktop, windows and unknown targets do not`() {
        func toggles(_ layer: Int?) -> Bool {
            DesktopClick(clickCount: 3, hasModifiers: false, windowLayer: layer)
                .shouldToggle(desktopLayer: desktopLayer)
        }
        #expect(toggles(-2147483624))
        #expect(!toggles(0))
        #expect(!toggles(25))
        #expect(!toggles(nil))
    }

    @Test func `modifier clicks are ignored`() {
        let click = DesktopClick(clickCount: 3, hasModifiers: true, windowLayer: desktopLayer)
        #expect(!click.shouldToggle(desktopLayer: desktopLayer))
    }
}

@Suite struct LookRotationTests {
    @Test func `hiding keeps the look and showing brings the next, then wraps`() {
        var looks = LookRotation(count: 3)
        var seen: [Int] = []
        for _ in 0..<4 {
            looks.didToggle(iconsVisible: false)
            seen.append(looks.index)
            looks.didToggle(iconsVisible: true)
            seen.append(looks.index)
        }
        #expect(seen == [0, 1, 1, 2, 2, 0, 0, 1])
    }

    @Test(arguments: [0, 1]) func `a single look or none stays put`(count: Int) {
        var looks = LookRotation(count: count)
        looks.didToggle(iconsVisible: true)
        #expect(looks.index == 0)
    }
}

@Suite struct HotkeyTests {
    @Test(arguments: [
        (2, [.control, .option], true), (2, [.command, .shift], true), (96, [], true),
        (8, [.command], false), (2, [.option], false), (2, [], false),
    ] as [(Int, Hotkey.Modifiers, Bool)])
    func `needs two modifiers or a function key`(code: Int, modifiers: Hotkey.Modifiers, safe: Bool) {
        #expect(Hotkey(keyCode: code, modifiers: modifiers, key: "x").isSafe == safe)
    }

    @Test func `reads like a menu shortcut`() {
        #expect(Hotkey(keyCode: 2, modifiers: [.command, .shift, .option, .control], key: "D").label == "⌃⌥⇧⌘D")
    }

    @Test func `survives saving, and rejects damaged preferences`() {
        let hotkey = Hotkey(keyCode: 2, modifiers: [.control, .option], key: "D")
        #expect(Hotkey(stored: hotkey.stored) == hotkey)
        #expect(Hotkey(stored: ["keyCode": 2]) == nil)
        #expect(Hotkey(stored: ["keyCode": 8, "modifiers": 8, "key": "C"]) == nil)
    }
}

@Suite struct UpdateOfferTests {
    let key = Curve25519.Signing.PrivateKey()
    let offer = UpdateOffer(
        version: "1.2", build: 5, minimumSystem: "14.4", archive: URL(string: "https://example.com/a.zip")!,
        sha256: "ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad")  // of "abc"

    func file(signedBy signer: Curve25519.Signing.PrivateKey) throws -> Data {
        let data = try JSONEncoder().encode(offer)
        return try JSONEncoder().encode(UpdateOffer.File(offer: data, signature: signer.signature(for: data)))
    }

    @Test func `accepts only our own signature`() throws {
        let ours = key.publicKey.rawRepresentation
        #expect(UpdateOffer(file: try file(signedBy: key), publicKey: ours) == offer)
        #expect(UpdateOffer(file: try file(signedBy: .init()), publicKey: ours) == nil)
        #expect(UpdateOffer(file: Data("<html>".utf8), publicKey: ours) == nil)
    }

    @Test func `rejects an offer changed after signing`() throws {
        let signed = try JSONDecoder().decode(UpdateOffer.File.self, from: file(signedBy: key))
        let changed = Data(String(decoding: signed.offer, as: UTF8.self).replacingOccurrences(of: "1.2", with: "9.9").utf8)
        let forged = try JSONEncoder().encode(UpdateOffer.File(offer: changed, signature: signed.signature))
        #expect(UpdateOffer(file: forged, publicKey: key.publicKey.rawRepresentation) == nil)
    }

    @Test(arguments: [(4, 14, 4, true), (4, 15, 0, true), (4, 14, 3, false), (5, 15, 0, false), (6, 15, 0, false)])
    func `only newer builds this macOS can run`(current: Int, major: Int, minor: Int, useful: Bool) {
        let system = OperatingSystemVersion(majorVersion: major, minorVersion: minor, patchVersion: 0)
        #expect(offer.isUseful(currentBuild: current, system: system) == useful)
    }

    @Test func `checks the download`() {
        #expect(offer.matches(Data("abc".utf8)))
        #expect(!offer.matches(Data("abd".utf8)))
    }
}
