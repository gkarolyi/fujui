import XCTest

@MainActor
final class ComparisonTests: XCTestCase {
    func testASidebarNormal() { exercise(variant: "A", width: 1000) }
    func testASidebarNarrow() { exercise(variant: "A", width: 680) }
    func testBLibraryNormal() { exercise(variant: "B", width: 1000) }
    func testBLibraryNarrow() { exercise(variant: "B", width: 680) }

    private func capture(_ app: XCUIApplication, _ name: String) {
        let image = XCTAttachment(screenshot: app.windows.firstMatch.screenshot())
        image.name = name
        image.lifetime = .keepAlways
        add(image)
    }

    private func assertContext(_ app: XCUIApplication, dirty: Bool) {
        XCTAssertTrue(app.staticTexts["C3 · Everyday"].exists)
        XCTAssertTrue(app.staticTexts[dirty ? "Unsaved changes" : "No unsaved changes"].exists)
    }

    private func exercise(variant: String, width: Int) {
        let app = XCUIApplication()
        app.launchArguments = ["--mock", "--compare-layouts", "--variant", variant, "--width", String(width)]
        app.launch()
        XCTAssertTrue(app.buttons["slot-3"].waitForExistence(timeout: 10))
        app.buttons["slot-3"].click()
        assertContext(app, dirty: false)
        let picker = app.popUpButtons["film-simulation"]
        XCTAssertEqual(picker.value as? String, "Provia")
        let originalDetails = app.staticTexts["recipe-details"].label
        let prefix = "\(variant)-\(width)"
        capture(app, "\(prefix)-01-original")
        picker.click()
        app.menuItems["Classic Chrome"].click()
        assertContext(app, dirty: true)
        XCTAssertEqual(picker.value as? String, "Classic Chrome")
        XCTAssertFalse(app.buttons["slot-1"].isEnabled)
        capture(app, "\(prefix)-02-draft")
        app.buttons["review-changes"].click()
        assertContext(app, dirty: true)
        XCTAssertTrue(app.staticTexts["before-simulation"].exists)
        XCTAssertEqual(app.staticTexts["before-simulation"].label, "Provia")
        XCTAssertEqual(app.staticTexts["after-simulation"].label, "Classic Chrome")
        capture(app, "\(prefix)-03-review")
        app.buttons["cancel-changes"].click()
        assertContext(app, dirty: false)
        XCTAssertEqual(picker.value as? String, "Provia")
        XCTAssertFalse(app.buttons["review-changes"].isEnabled)
        capture(app, "\(prefix)-04-cancelled")
        app.buttons["slot-1"].click()
        app.buttons["slot-3"].click()
        XCTAssertEqual(picker.value as? String, "Provia")
        XCTAssertEqual(app.staticTexts["recipe-details"].label, originalDetails)
        app.terminate()
    }

    func testSwitchingVariantPreservesReviewAndCancellation() {
        let app = XCUIApplication()
        app.launchArguments = ["--mock", "--compare-layouts", "--variant", "A", "--width", "1000"]
        app.launch()
        app.buttons["slot-3"].click()
        app.popUpButtons["film-simulation"].click()
        app.menuItems["Classic Chrome"].click()
        app.buttons["review-changes"].click()
        app.radioButtons["B · Library"].click()
        assertContext(app, dirty: true)
        XCTAssertEqual(app.staticTexts["after-simulation"].label, "Classic Chrome")
        app.buttons["cancel-changes"].click()
        XCTAssertEqual(app.popUpButtons["film-simulation"].value as? String, "Provia")
        app.terminate()
    }
}
