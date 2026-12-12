import CucumberSwift
import XCTest

// The test process drives the app through XCUIApplication. The app is a process of its own.
nonisolated(unsafe) private var app = XCUIApplication()

extension Cucumber: @retroactive StepImplementation {
    public var bundle: Bundle {
        class ThisBundle {}
        return Bundle(for: ThisBundle.self)
    }

    public func setupSteps() {
        // The test bundle is built without code coverage, so CucumberSwift's automatic setting measures nothing.
        Cucumber.coverage = true
        Given("the greeter app is running") { _, _ in
            app = XCUIApplication()
            // The app is built with code coverage and the test bundle is not, so CucumberSwift scores the app's code
            // only if the app writes its counters where CucumberSwift reads them.
            app.launchEnvironment.merge(Cucumber.coverageEnvironment(forProcess: "Greeter")) { _, new in new }
            app.launch()
            XCTAssertEqual(app.staticTexts["reply"].value as? String, "Ready")
        }
        When("I greet {string}") { match, _ in
            let name = app.textFields["name"]
            name.click()
            name.typeText(try match.first(\.string))
            app.buttons["greet"].click()
        }
        Then("the reply is {string}") { match, _ in
            XCTAssertEqual(app.staticTexts["reply"].value as? String, try match.first(\.string))
        }
        AfterScenario { _ in
            app.terminate()
        }
    }
}
