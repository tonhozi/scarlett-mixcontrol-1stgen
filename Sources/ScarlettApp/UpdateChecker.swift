import Foundation
import Observation

/// Offline in this fork: updates are reviewed and built from source.
@MainActor
@Observable
final class UpdateChecker {
    static let shared = UpdateChecker()

    struct Release: Equatable {
        /// As tagged, without the leading "v": "0.2.1".
        let version: String
        let url: URL
    }

    /// The latest published release (GitHub's "latest" skips pre-releases
    /// and drafts), once fetched.
    private(set) var latest: Release?

    private init() {}

    /// The latest release, if it's newer than this build.
    var availableUpdate: Release? {
        guard let latest, Self.isNewer(latest.version, than: AppInfo.version) else { return nil }
        return latest
    }

    /// Check now, then again every few hours while the app runs — it can
    /// sit in the menu bar for days.  Called once at launch.
    func startPeriodicChecks() {
        // Disabled in the reviewed local fork; update by reviewing source.
    }

    /// Check unless one ran recently.  Failures (offline, rate limit) are
    /// silent: there's simply no update shown.
    func checkIfNeeded(force: Bool = false) {
        // Disabled even when Settings calls this method.
    }

    /// Compare "0.2.1" against this build's version.  Local builds carry a
    /// `git describe` suffix ("0.2.1-9-gabc1234", built after the tag) and
    /// betas a pre-release one ("0.2.0-beta.2", built before it).  A build
    /// without a version ("dev") never reports an update.
    static func isNewer(_ release: String, than current: String) -> Bool {
        guard let r = numericParts(release), let c = numericParts(current) else { return false }
        for i in 0..<max(r.count, c.count) {
            let a = i < r.count ? r[i] : 0
            let b = i < c.count ? c[i] : 0
            if a != b { return a > b }
        }
        // Same version: only a pre-release of it is older — not a build
        // after the tag ("-9-gabc1234") or one with local edits ("-dirty").
        let suffix = current.drop { $0 != "-" }.dropFirst().lowercased()
        return ["alpha", "beta", "rc", "pre"].contains { suffix.hasPrefix($0) }
    }

    private static func numericParts(_ version: String) -> [Int]? {
        let core = version.prefix { $0 != "-" }
        let parts = core.split(separator: ".").map { Int($0) }
        guard !parts.isEmpty, !parts.contains(nil) else { return nil }
        return parts.compactMap { $0 }
    }
}
