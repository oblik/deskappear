import CryptoKit
import Foundation

/// A newer version of the app, as described by the signed file it checks once a day.
///
/// The signature is the app's own, separate from Apple's, so updates are trusted the
/// same way before and after the app is signed with a Developer ID.
public struct UpdateOffer: Codable, Equatable, Sendable {
    public let version: String
    public let build: Int
    /// The oldest macOS it runs on, such as "14.0".
    public let minimumSystem: String
    public let archive: URL
    /// Of the archive, in lowercase hexadecimal.
    public let sha256: String

    public init(version: String, build: Int, minimumSystem: String, archive: URL, sha256: String) {
        self.version = version
        self.build = build
        self.minimumSystem = minimumSystem
        self.archive = archive
        self.sha256 = sha256
    }

    /// The file holds the offer exactly as it was signed, next to its signature.
    public struct File: Codable {
        public let offer: Data
        public let signature: Data

        public init(offer: Data, signature: Data) {
            self.offer = offer
            self.signature = signature
        }
    }

    /// `nil` unless the file was signed with the key that belongs to `publicKey`.
    public init?(file: Data, publicKey: Data) {
        guard let file = try? JSONDecoder().decode(File.self, from: file),
              let key = try? Curve25519.Signing.PublicKey(rawRepresentation: publicKey),
              key.isValidSignature(file.signature, for: file.offer),
              let offer = try? JSONDecoder().decode(Self.self, from: file.offer) else { return nil }
        self = offer
    }

    /// Never goes back to an older build, even if an old signed file is served again.
    public func isUseful(currentBuild: Int, system: OperatingSystemVersion) -> Bool {
        let parts = minimumSystem.split(separator: ".").map { Int($0) ?? .max }
        let needed = [0, 1, 2].map { $0 < parts.count ? parts[$0] : 0 }
        let running = [system.majorVersion, system.minorVersion, system.patchVersion]
        return build > currentBuild && !running.lexicographicallyPrecedes(needed)
    }

    public func matches(_ archive: Data) -> Bool {
        SHA256.hash(data: archive).map { String(format: "%02x", $0) }.joined() == sha256
    }
}
