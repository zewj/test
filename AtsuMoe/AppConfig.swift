import Foundation

/// Central place for everything that is specific to the wrapped website.
enum AppConfig {
    /// The page the app opens on first launch and when you tap Home.
    static let homeURL = URL(string: "https://atsu.moe")!

    /// Hosts that stay inside the app. Subdomains of these are allowed too.
    /// Links to any other host open in Safari.
    static let internalHosts: Set<String> = ["atsu.moe"]

    /// Added to WebKit's user agent so the site can tell requests come from the app.
    static let userAgentSuffix = "AtsuMoe-iOS/1.0"

    /// UserDefaults key used to reopen the last page you were on.
    static let lastURLKey = "lastVisitedURL"

    static func isInternal(_ url: URL) -> Bool {
        guard let host = url.host()?.lowercased() else { return false }
        return internalHosts.contains { host == $0 || host.hasSuffix("." + $0) }
    }
}
