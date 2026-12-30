import AppKit
import DesktopCore

/// Keeps the app up to date, quietly. Once a day it fetches one small signed file, and only
/// when that names a newer version does it download anything. It sends nothing about you or
/// your Mac, and does nothing at all when switched off.
///
/// The fetching is left to macOS's own `curl`, which costs the app no memory in between.
final class Updater {
    private static let offKey = "updatesOff"
    private static let day: TimeInterval = 24 * 60 * 60

    private let isBusy: () -> Bool
    private let daily = NSBackgroundActivityScheduler(identifier: "updates")
    private var work: Task<Void, Never>?

    /// A newer version that couldn't replace this copy, for example because it runs from the disk image.
    private(set) var manualVersion: String?

    init(isBusy: @escaping () -> Bool) {
        self.isBusy = isBusy
    }

    var isOn: Bool {
        get { !UserDefaults.standard.bool(forKey: Self.offKey) }
        set {
            UserDefaults.standard.set(!newValue, forKey: Self.offKey)
            newValue ? start() : stop()
        }
    }

    func start() {
        guard isOn, Self.address != nil else { return }
        check()
        daily.repeats = true
        daily.interval = Self.day
        daily.tolerance = Self.day / 4
        daily.schedule { [weak self] finished in
            Task { @MainActor in self?.check() }
            finished(.finished)
        }
    }

    private func stop() {
        daily.invalidate()
        work?.cancel()
    }

    private func check() {
        guard work == nil else { return }
        work = Task {
            // Failing is fine: being offline is normal, and it tries again tomorrow.
            try? await update()
            work = nil
        }
    }

    private func update() async throws {
        let app = Bundle.main.bundleURL
        guard let address = Self.address, let key = Self.publicKey, let build = Self.build(of: app) else { return }

        let folder = FileManager.default.temporaryDirectory.appending(path: "deskappear-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: folder) }

        let file = folder.appending(path: "update.json")
        try await Self.fetch(address, to: file)
        guard let offer = UpdateOffer(file: try Data(contentsOf: file), publicKey: key),
              offer.isUseful(currentBuild: build, system: ProcessInfo.processInfo.operatingSystemVersion) else { return }

        guard Self.canReplace(app) else {
            manualVersion = offer.version
            return
        }
        let archive = folder.appending(path: "update.zip")
        try await Self.fetch(offer.archive, to: archive)
        guard offer.matches(try Data(contentsOf: archive)) else { return }
        try await Self.run("/usr/bin/ditto", "-x", "-k", archive.path, folder.path)
        let new = folder.appending(path: "Deskappear.app")
        guard Self.build(of: new) == offer.build else { return }

        // Never restart under someone's pointer.
        while isBusy() { try await Task.sleep(for: .seconds(30)) }
        try Task.checkCancellation()
        do {
            _ = try FileManager.default.replaceItemAt(app, withItemAt: new, options: .usingNewMetadataOnly)
        } catch {
            manualVersion = offer.version
            return
        }
        try? FileManager.default.removeItem(at: folder)  // quitting skips the cleanup above
        Self.relaunch(app)
    }

    // MARK: Steps

    private static let address = (Bundle.main.object(forInfoDictionaryKey: "UpdateAddress") as? String).flatMap(URL.init)
    private static let publicKey = (Bundle.main.object(forInfoDictionaryKey: "UpdateKey") as? String)
        .flatMap { Data(base64Encoded: $0) }

    private static func build(of app: URL) -> Int? {
        let info = NSDictionary(contentsOf: app.appending(path: "Contents/Info.plist"))
        guard info?["CFBundleIdentifier"] as? String == Bundle.main.bundleIdentifier else { return nil }
        return (info?["CFBundleVersion"] as? String).flatMap(Int.init)
    }

    /// Not from the disk image, nor from the read-only copy macOS makes of an app that was never moved.
    private static func canReplace(_ app: URL) -> Bool {
        let folder = app.deletingLastPathComponent().path
        return FileManager.default.isWritableFile(atPath: app.path) && FileManager.default.isWritableFile(atPath: folder)
    }

    /// Ignores the person's own curl settings, and doesn't name the app or its version.
    private static func fetch(_ address: URL, to file: URL) async throws {
        try await run(
            "/usr/bin/curl", "-q", "-fsSL", "--proto-redir", "=https", "--max-time", "300", "--max-filesize", "50000000",
            "-A", "", "-o", file.path, address.absoluteString)
    }

    private static func run(_ tool: String, _ arguments: String...) async throws {
        let process = Process()
        process.executableURL = URL(filePath: tool)
        process.arguments = arguments
        process.standardOutput = FileHandle.nullDevice
        process.standardError = FileHandle.nullDevice
        let status = try await withCheckedThrowingContinuation { (done: CheckedContinuation<Int32, any Error>) in
            process.terminationHandler = { done.resume(returning: $0.terminationStatus) }
            do {
                try process.run()
            } catch {
                process.terminationHandler = nil
                done.resume(throwing: error)
            }
        }
        guard status == 0 else { throw CocoaError(.fileReadUnknown) }
        try Task.checkCancellation()
    }

    /// Opens the new version, without a window, once this one has quit.
    private static func relaunch(_ app: URL) {
        let shell = Process()
        shell.executableURL = URL(filePath: "/bin/sh")
        shell.arguments = [
            "-c", "while kill -0 \"$1\" 2>/dev/null; do sleep 0.1; done; exec /usr/bin/open -g \"$2\"",
            "sh", String(ProcessInfo.processInfo.processIdentifier), app.path,
        ]
        guard (try? shell.run()) != nil else { return }
        NSApp.terminate(nil)
    }
}
