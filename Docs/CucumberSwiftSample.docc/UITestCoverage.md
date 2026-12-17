# UITestCoverage

Score the code of an app that a UI test launches, with CucumberSwift's code coverage, redundancy and redundant-step scores.

## Overview

| | |
|---|---|
| Platform | macOS |
| Test target | A UI test bundle, `GreeterUITests`, that tests an app, `Greeter`, with a macOS 14.0 deployment target. The app builds in Swift 6 language mode and the test bundle in Swift 5 language mode |
| Xcode | 16.3 or later |
| CucumberSwift | 6.11.0 or later, the first that scores code in another process |
| Source | [`Tuist/UITestCoverage`](https://github.com/cucumberswift/CucumberSwiftSample/tree/main/Tuist/UITestCoverage) |
| README | [UITestCoverage's README](https://github.com/cucumberswift/CucumberSwiftSample/blob/main/Tuist/UITestCoverage/README.md) |

### Scoring the launched app

The app runs in a process of its own, so the test process has none of its code. The test bundle is built without code coverage, and `setupSteps()` sets no `Cucumber.coverage`, because CucumberSwift measures by default when an app built with code coverage is next to the UI test runner. The step that launches the app merges `Cucumber.coverageEnvironment(forProcess: "Greeter")` into the app's `launchEnvironment`. The app then writes its code coverage counters to a file that CucumberSwift reads at each step, and CucumberSwift scores each scenario by the app code it ran.

- `Project.swift` builds the app with code coverage through its build settings, and the test bundle without it. The scheme's code coverage option stays off, because Xcode then replaces the `LLVM_PROFILE_FILE` that the test sets in `launchEnvironment`.
- The Background launches the app, so the redundancy leaves that code out.
- "Greet someone by name" and "Greet someone else" run the same app code, so one of them is redundant.

### Running the sample

From the repository root, with Xcode 16.3 or later and mise:

```bash
mise install
mise run test UITestCoverage
```

The first run asks you to allow Xcode to control your computer.
