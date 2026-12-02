import XCTest
@testable import OpenBlocker

final class CountSettingTests: XCTestCase {
    func testCountIsOnByDefault() {
        XCTAssertTrue(CountManager.enabledByDefault)
    }
    
    func testSettingsLineIsShort() {
        let words = CountManager.summary.split(separator: " ")
        XCTAssertLessThanOrEqual(words.count, 8)
        XCTAssertTrue(CountManager.summary.contains("No personal data"))
    }
    
    func testPrivacyPageSaysExactlyWhatIsSent() {
        let text = CountManager.disclosure
        XCTAssertTrue(text.contains("anonymous install ID"))
        XCTAssertTrue(text.contains("\"block completed\" event"))
        XCTAssertTrue(text.contains("app version"))
        XCTAssertTrue(text.contains("No app names"))
        XCTAssertTrue(text.contains("no personal data"))
    }
    
    func testCopyHasNoOptInWordingOrEmDashes() {
        for text in [CountManager.summary, CountManager.disclosure] {
            XCTAssertFalse(text.localizedCaseInsensitiveContains("opt-in"))
            XCTAssertFalse(text.localizedCaseInsensitiveContains("off by default"))
            XCTAssertFalse(text.contains("\u{2014}"), "no em dashes in copy")
        }
    }
}

/// The app's web pages live on opena.tech; the old vercel.app host is gone.
final class LinkDomainTests: XCTestCase {
    func testLinksUseOpenaTech() {
        XCTAssertEqual(OpenBlockerLinks.projectPage.absoluteString, "https://opena.tech/open-blocker")
        XCTAssertEqual(OpenBlockerLinks.privacy.absoluteString, "https://opena.tech/open-blocker/privacy")
        XCTAssertEqual(OpenBlockerLinks.feedback.absoluteString, "https://opena.tech/open-blocker/support")
    }
    
    func testNoSourceStringContainsVercelApp() throws {
        // ios/OpenBlockerTests/<this file> -> ios/
        let ios = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
        let roots = ["OpenBlocker", "OpenBlockerMonitor", "Config", "project.yml"].map { ios.appendingPathComponent($0) }
        let banned = "vercel" + ".app"
        var checked = 0
        var offenders: [String] = []
        for root in roots {
            var files: [URL] = []
            var isDir: ObjCBool = false
            guard FileManager.default.fileExists(atPath: root.path, isDirectory: &isDir) else { continue }
            if isDir.boolValue {
                let e = FileManager.default.enumerator(at: root, includingPropertiesForKeys: nil)
                while let url = e?.nextObject() as? URL {
                    if ["swift", "plist", "strings", "xcconfig", "json", "entitlements", "yml"].contains(url.pathExtension) { files.append(url) }
                }
            } else {
                files.append(root)
            }
            for file in files {
                guard let text = try? String(contentsOf: file, encoding: .utf8) else { continue }
                checked += 1
                if text.contains(banned) { offenders.append(file.lastPathComponent) }
            }
        }
        try XCTSkipIf(checked == 0, "source tree not reachable from this test run")
        XCTAssertGreaterThan(checked, 20)
        XCTAssertEqual(offenders, [], "files still mentioning \(banned)")
        // Also the built Info.plist.
        let info = Bundle.main.infoDictionary?.description ?? ""
        XCTAssertFalse(info.contains(banned))
    }
}

/// The "Share Open Blocker" row shares the App Store page with a short line.
final class ShareOpenBlockerTests: XCTestCase {
    func testSharesAppStoreLink() {
        XCTAssertEqual(ShareOpenBlocker.url.absoluteString, "https://apps.apple.com/app/id6824046126")
        XCTAssertEqual(ShareOpenBlocker.rowTitle, "Share Open Blocker")
        XCTAssertEqual(ShareOpenBlocker.icon, "square.and.arrow.up")
        XCTAssertEqual(ShareOpenBlocker.subject, "Open Blocker")
    }
    
    func testShareMessageCopy() {
        let text = ShareOpenBlocker.message
        XCTAssertTrue(text.contains("physical key"))
        XCTAssertTrue(text.contains("Free and open source"))
        for copy in [text, ShareOpenBlocker.rowTitle, ShareOpenBlocker.subject] {
            XCTAssertFalse(copy.contains("\u{2014}"), "no em dashes in copy")
        }
    }
}
