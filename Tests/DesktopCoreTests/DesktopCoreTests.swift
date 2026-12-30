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
