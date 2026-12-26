import XCTest

final class CompositorUITests: XCTestCase {
    override func setUpWithError() throws { continueAfterFailure = false }

    @MainActor
    func testCreateCanvasAndNavigation() throws {
        let app = XCUIApplication()
        app.launch()
        // The current document-family landing page precedes the canvas form.
        let primary = app.buttons["familyStart.primary"]
        if primary.waitForExistence(timeout: 5) { primary.click() }
        XCTAssertTrue(app.textFields["widthInput"].waitForExistence(timeout: 5))
        let width = app.textFields["widthInput"]
        width.click()
        width.typeKey("a", modifierFlags: .command)
        width.typeText("0")
        XCTAssertFalse(app.buttons["createCanvas"].isEnabled)
        width.typeKey("a", modifierFlags: .command)
        width.typeText("1200")
        let height = app.textFields["heightInput"]
        height.click()
        height.typeKey("a", modifierFlags: .command)
        height.typeText("800")
        app.buttons["createCanvas"].click()
        let dimensions = app.staticTexts["canvasDimensions"]
        XCTAssertTrue(dimensions.waitForExistence(timeout: 5))
        func displayedText(_ element: XCUIElement) -> String {
            (element.value as? String).flatMap { $0.isEmpty ? nil : $0 } ?? element.label
        }
        let pixelSize = displayedText(dimensions).replacingOccurrences(of: ",", with: "")
        XCTAssertTrue(pixelSize.contains("1200 × 800"), "Observed dimensions: \(pixelSize)")
        let actualPixels = app.buttons["actualPixels"]
        actualPixels.click()
        XCTAssertEqual(actualPixels.label, 100.0.formatted(.number) + "%", "Actual-pixel zoom label")
        app.typeKey("=", modifierFlags: .command)
        XCTAssertEqual(actualPixels.label, 125.0.formatted(.number) + "%")
        app.buttons["fitCanvas"].click()
        let screenshot = XCTAttachment(screenshot: app.screenshot())
        screenshot.name = "Editor foundation"
        screenshot.lifetime = .keepAlways
        add(screenshot)
        XCTAssertEqual(displayedText(dimensions).replacingOccurrences(of: ",", with: ""), pixelSize)
    }

    @MainActor
    func testLaunchPerformance() throws {
        // Explicit macOS baseline: includes XCTest launch/idle/accessibility overhead.
        let app = XCUIApplication()
        var samples: [Double] = []
        for _ in 0..<5 {
            app.terminate()
            let start = ProcessInfo.processInfo.systemUptime
            app.launch()
            XCTAssertTrue(app.buttons["familyStart.primary"].waitForExistence(timeout: 5))
            samples.append(ProcessInfo.processInfo.systemUptime - start)
        }
        print("LAUNCH_TO_READY_SECONDS: \(samples)")
        print("LAUNCH_TO_READY_MEDIAN: \(samples.sorted()[2])")
    }
}
