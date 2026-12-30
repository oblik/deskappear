import AppKit

/// Asks an app to quit normally, so a copy in progress can object, and reopens it
/// once it has gone. Keeps waiting up to ten minutes in case the user is answering
/// a prompt, so Finder is not left closed.
func relaunch(bundleIdentifier: String) async {
    let running = NSRunningApplication.runningApplications(withBundleIdentifier: bundleIdentifier).first
    guard let url = running?.bundleURL
        ?? NSWorkspace.shared.urlForApplication(withBundleIdentifier: bundleIdentifier)
    else {
        // Checked before quitting: never close an app we can't find again.
        logger.error("Can't locate \(bundleIdentifier, privacy: .public), not restarting it")
        return
    }
    if let running {
        // Ask the kernel: `isTerminated` was still false here after Finder had quit.
        let pid = running.processIdentifier
        running.terminate()
        for _ in 0..<6000 where isAlive(pid) {
            try? await Task.sleep(for: .milliseconds(100))
        }
    }
    let options = NSWorkspace.OpenConfiguration()
    options.activates = false

    // Confirm the new process is really there, and try again if it isn't.
    for attempt in 1...20 {
        do {
            let app = try await NSWorkspace.shared.openApplication(at: url, configuration: options)
            try? await Task.sleep(for: .milliseconds(300))
            if isAlive(app.processIdentifier) {
                logger.notice("Reopened \(bundleIdentifier, privacy: .public), attempt \(attempt)")
                return
            }
        } catch {
            logger.error("Could not reopen \(bundleIdentifier, privacy: .public): \(error.localizedDescription, privacy: .public)")
            try? await Task.sleep(for: .milliseconds(300))
        }
    }
}

private func isAlive(_ pid: pid_t) -> Bool {
    pid > 0 && kill(pid, 0) == 0
}
