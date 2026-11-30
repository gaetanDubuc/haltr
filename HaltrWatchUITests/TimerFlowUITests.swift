import XCTest

/// Drives every Watch screen on the simulator and attaches a screenshot of each step.
final class TimerFlowUITests: XCTestCase {
    private var app: XCUIApplication!

    override func setUp() {
        continueAfterFailure = false
        app = XCUIApplication()
        app.launchArguments = ["-resetDefaults", "YES"]
        app.launch()
    }

    private func shot(_ name: String) {
        let a = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        a.name = name
        a.lifetime = .keepAlways
        add(a)
    }

    func testRunPauseCancel() {
        shot("01-list")
        app.buttons["tile-45"].tap()
        XCTAssertTrue(app.buttons["pause.fill"].waitForExistence(timeout: 3), "running page did not open")
        shot("02-running")
        app.buttons["pause.fill"].tap()
        XCTAssertTrue(app.buttons["play.fill"].waitForExistence(timeout: 2))
        shot("03-paused")
        app.buttons["play.fill"].tap()
        app.buttons["xmark"].tap()
        XCTAssertTrue(app.buttons["tile-45"].waitForExistence(timeout: 3), "cancel did not return to the list")
        shot("04-after-cancel")
    }

    func testGestures() {
        app.buttons["tile-45"].tap()
        XCTAssertTrue(app.buttons["pause.fill"].waitForExistence(timeout: 3))
        app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.38)).tap() // tap the ring
        XCTAssertTrue(app.buttons["play.fill"].waitForExistence(timeout: 2), "single tap did not pause")
        shot("15-tap-paused")
        app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.38)).doubleTap()
        XCTAssertTrue(app.buttons["tile-45"].waitForExistence(timeout: 3), "double tap did not reset to the list")
    }

    func testDoubleTapStopsFinished() {
        app.terminate()
        app.launchArguments += ["-demoTimer", "1"]
        app.launch()
        XCTAssertTrue(app.staticTexts["Terminé"].waitForExistence(timeout: 8))
        app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.45)).doubleTap()
        XCTAssertFalse(app.staticTexts["Terminé"].waitForExistence(timeout: 2), "double tap did not stop Terminé")
        XCTAssertTrue(app.buttons["tile-45"].waitForExistence(timeout: 3), "not back on the list")
    }

    func testFinishRepeatStop() {
        app.terminate()
        app.launchArguments += ["-demoTimer", "2"]
        app.launch()
        XCTAssertTrue(app.buttons["arrow.counterclockwise"].waitForExistence(timeout: 8), "Terminé page did not open")
        XCTAssertTrue(app.staticTexts["Terminé"].exists)
        shot("05-finished")
        app.buttons["arrow.counterclockwise"].tap()
        XCTAssertTrue(app.buttons["pause.fill"].waitForExistence(timeout: 3), "repeat did not restart the timer")
        shot("06-repeated")
        XCTAssertTrue(app.buttons["xmark"].waitForExistence(timeout: 2))
        XCTAssertTrue(app.buttons["arrow.counterclockwise"].waitForExistence(timeout: 8), "repeated timer did not finish")
        app.buttons["xmark"].firstMatch.tap()
        XCTAssertFalse(app.staticTexts["Terminé"].waitForExistence(timeout: 2), "stop did not close Terminé")
        shot("07-after-stop")
    }

    func testCustomAndEdit() {
        app.swipeUp()
        app.buttons["add"].tap()
        XCTAssertTrue(app.buttons["Démarrer"].waitForExistence(timeout: 3), "custom picker did not open")
        shot("08-custom")
        app.buttons["Démarrer"].tap()
        XCTAssertTrue(app.buttons["pause.fill"].waitForExistence(timeout: 3), "custom start did not open running page")
        shot("09-custom-running")
        app.buttons["xmark"].tap()
        XCUIDevice.shared.rotateDigitalCrown(delta: 0.3) // scroll the list, a swipe would jump to the Exercices page
        app.buttons["Modifier"].tap()
        shot("10-editing")
        app.buttons["tile-75"].tap()
        XCTAssertFalse(app.buttons["tile-75"].exists, "edit mode did not remove the tile")
        app.buttons["OK"].tap()
        shot("11-after-edit")
    }

    func testExercises() {
        // Second page of the vertical TabView.
        app.swipeUp(); app.swipeUp(); app.swipeUp()
        let field = app.textFields["Nouvel exercice"]
        XCTAssertTrue(field.waitForExistence(timeout: 3), "exercises page not reached")
        shot("12-exercises")
        field.tap()
        app.typeText("Squat")
        app.buttons["OK"].tap() // the Watch keyboard confirms with OK, not Return
        let row = app.buttons["Squat"].firstMatch // the store persists between runs
        XCTAssertTrue(row.waitForExistence(timeout: 3), "exercise not added")
        row.tap()
        shot("13-exercise-detail")
        app.buttons["Ajouter la série"].tap()
        app.swipeUp(); app.swipeUp() // the logged set is below the steppers (the crown drives the focused stepper)
        XCTAssertTrue(app.staticTexts["Série 1"].firstMatch.waitForExistence(timeout: 2), "set not logged")
        shot("14-set-logged")
    }
}
