# UITestCoverage

Score the code of an app that a UI test launches, with CucumberSwift's code coverage, redundancy and redundant-step scores.

**CucumberSwift version:** 6.11.0 or later, the first that scores code in another process.

[UITestCoverage in the documentation](https://cucumberswift.org/CucumberSwiftSample/documentation/cucumberswiftsample/uitestcoverage/) says what it shows, its platform and test target, and the Xcode and CucumberSwift it needs.

## What it shows

A macOS app, `Greeter`, shows a text field, a Greet button and a reply. The UI test target, `GreeterUITests`, runs `Tests/Features/Greeting.feature` against it. The app runs in a process of its own, so the test process has none of its code.

- `Tests/StepDefinitions.swift` sets `Cucumber.coverage = true`, because the test bundle is built without code coverage and CucumberSwift measures only a build with it by default. It launches the app with `Cucumber.coverageEnvironment(forProcess: "Greeter")` merged into `launchEnvironment`. The app writes its code coverage counters to a file that CucumberSwift reads at each step.
- `Project.swift` builds the app with code coverage, through the build settings `OTHER_SWIFT_FLAGS` and `OTHER_LDFLAGS`, and the test bundle without it. The scheme leaves its code coverage option off, because with that option Xcode sets `LLVM_PROFILE_FILE` in the app's environment, and the `launchEnvironment` that the test sets loses.
- The feature's Background launches the app, so the scores leave that code out of the redundancy. "Greet someone by name" and "Greet someone else" run the same app code, so one of them is redundant.

## Run it

You need Xcode 16.3 or later and [mise](https://mise.jdx.dev). A UI test controls the app, so the first run asks you to allow Xcode to control your computer. From the repository root:

```bash
mise install
mise run test UITestCoverage
```

The test output ends with the feature's scores, and the feature file shows a warning at each redundant step. `scripts/test-sample.sh` also reads the run's `manifest.json` and fails unless it lists the app's binary and every scenario ran the app's code.

## Copy it into a project of your own

Build the app's target with code coverage through its build settings, `OTHER_SWIFT_FLAGS = -profile-generate -profile-coverage-mapping` and `OTHER_LDFLAGS = -fprofile-instr-generate`, and leave the scheme's code coverage option off. In a step or a hook, launch the app with the environment that `Cucumber.coverageEnvironment(forProcess:)` returns:

```swift
app.launchEnvironment.merge(Cucumber.coverageEnvironment(forProcess: "Greeter")) { _, new in new }
app.launch()
```

A debug build of a SwiftUI app keeps its code in `Greeter.debug.dylib`, inside the app. CucumberSwift finds it in the folder where Xcode builds the products.
