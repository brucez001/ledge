import XCTest
@testable import Ledge

final class SafariUserAgentTests: XCTestCase {

    func testUsesInstalledSafariVersion() {
        XCTAssertEqual(
            SafariUserAgent.applicationName(installedSafariVersion: "27.0", macOSMajorVersion: 27),
            "Version/27.0 Safari/605.1.15"
        )
    }

    func testKeepsPointReleaseOfInstalledSafari() {
        XCTAssertEqual(
            SafariUserAgent.applicationName(installedSafariVersion: "17.4.1", macOSMajorVersion: 14),
            "Version/17.4.1 Safari/605.1.15"
        )
    }

    func testSafariUpdatedBeyondItsMacOSReleaseIsReportedAsInstalled() {
        XCTAssertEqual(
            SafariUserAgent.applicationName(installedSafariVersion: "26.1", macOSMajorVersion: 14),
            "Version/26.1 Safari/605.1.15"
        )
    }

    func testMissingSafariFallsBackToTheMacOSRelease() {
        XCTAssertEqual(
            SafariUserAgent.applicationName(installedSafariVersion: nil, macOSMajorVersion: 15),
            "Version/18.0 Safari/605.1.15"
        )
    }

    func testMalformedSafariVersionFallsBackToTheMacOSRelease() {
        for version in ["", "27.", ".1", "27.0 beta", "27.0.1.2", "²⁷.0"] {
            XCTAssertEqual(
                SafariUserAgent.applicationName(installedSafariVersion: version, macOSMajorVersion: 27),
                "Version/27.0 Safari/605.1.15",
                "for \(version.debugDescription)"
            )
        }
    }

    func testBundledSafariVersionTracksMacOS() {
        XCTAssertEqual(SafariUserAgent.bundledSafariVersion(macOSMajorVersion: 14), "17.0")
        XCTAssertEqual(SafariUserAgent.bundledSafariVersion(macOSMajorVersion: 15), "18.0")
        XCTAssertEqual(SafariUserAgent.bundledSafariVersion(macOSMajorVersion: 26), "26.0")
        XCTAssertEqual(SafariUserAgent.bundledSafariVersion(macOSMajorVersion: 27), "27.0")
    }
}
