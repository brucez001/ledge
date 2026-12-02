import Foundation

/// The application name WebKit appends to its user agent so pages see the
/// same browser as Safari on this Mac. Sites gate sign-in and features on the
/// Safari version, so it follows the installed Safari rather than a fixed
/// release that would age into an "unsupported browser" warning.
enum SafariUserAgent {
    /// Apple has frozen Safari's WebKit token at this value since Safari 11.
    private static let webKitToken = "Safari/605.1.15"
    private static let safariURL = URL(fileURLWithPath: "/Applications/Safari.app")

    static let applicationName = applicationName(
        installedSafariVersion: Bundle(url: safariURL)?
            .object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String,
        macOSMajorVersion: ProcessInfo.processInfo.operatingSystemVersion.majorVersion
    )

    static func applicationName(installedSafariVersion: String?, macOSMajorVersion: Int) -> String {
        let version = installedSafariVersion.flatMap(validVersion)
            ?? bundledSafariVersion(macOSMajorVersion: macOSMajorVersion)
        return "Version/\(version) \(webKitToken)"
    }

    /// The Safari release that ships with a macOS major version: Safari 17
    /// with macOS 14 and 18 with macOS 15, after which both share a number.
    static func bundledSafariVersion(macOSMajorVersion: Int) -> String {
        let major = macOSMajorVersion >= 26 ? macOSMajorVersion : macOSMajorVersion + 3
        return "\(major).0"
    }

    private static func validVersion(_ version: String) -> String? {
        let components = version.split(separator: ".", omittingEmptySubsequences: false)
        guard (1...3).contains(components.count),
              components.allSatisfy({ !$0.isEmpty && $0.allSatisfy(\.isASCIIDigit) })
        else { return nil }
        return version
    }
}

private extension Character {
    var isASCIIDigit: Bool { isASCII && isNumber }
}
