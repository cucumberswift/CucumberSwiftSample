import ProjectDescription

// A macOS app, Greeter, and a UI test bundle, GreeterUITests, that runs the feature files in Tests/Features against it.
// The app runs in a process of its own, so CucumberSwift scores its code only when the test launches it with
// `Cucumber.coverageEnvironment(forProcess:)`. See Tests/StepDefinitions.swift.
//
// The sample depends on the latest CucumberSwift release. To build it against a local CucumberSwift checkout instead,
// set CUCUMBER_SWIFT_PATH and generate through mise, from anywhere in this repository:
//
//     CUCUMBER_SWIFT_PATH=~/src/CucumberSwift mise run generate
let cucumberSwift: Package = {
    let path = Environment.cucumberSwiftPath.getString(default: "")
    guard path.isEmpty else { return .local(path: .path(path)) }
    return .remote(url: "https://github.com/cucumberswift/CucumberSwift", requirement: .upToNextMajor(from: "6.11.0"))
}()

let project = Project(
    name: "UITestCoverage",
    packages: [cucumberSwift],
    targets: [
        .target(
            name: "Greeter",
            destinations: .macOS,
            product: .app,
            bundleId: "org.cucumberswift.samples.Greeter",
            deploymentTargets: .macOS("14.0"),
            infoPlist: .default,
            sources: ["App/**/*.swift"],
            settings: .settings(base: [
                "SWIFT_VERSION": "6.0",
                "CODE_SIGN_IDENTITY": "-",
                // The app is built with code coverage by these flags, not by the scheme's code coverage option: with that
                // option Xcode sets LLVM_PROFILE_FILE in the app's environment to a file of its own, and the
                // `launchEnvironment` that the test sets loses.
                "OTHER_SWIFT_FLAGS": "$(inherited) -profile-generate -profile-coverage-mapping",
                "OTHER_LDFLAGS": "$(inherited) -fprofile-instr-generate",
            ])
        ),
        .target(
            name: "GreeterUITests",
            destinations: .macOS,
            product: .uiTests,
            bundleId: "org.cucumberswift.samples.GreeterUITests",
            deploymentTargets: .macOS("14.0"),
            infoPlist: .default,
            sources: ["Tests/**/*.swift"],
            // A folder reference keeps the feature files in a "Features" folder inside the test bundle.
            resources: [.folderReference(path: "Tests/Features")],
            dependencies: [
                .target(name: "Greeter"),
                .package(product: "CucumberSwift"),
                .package(product: "CucumberSwiftLint", type: .plugin),
            ],
            settings: .settings(base: [
                // XCUIApplication is main-actor isolated, and CucumberSwift runs the steps on the main thread.
                "SWIFT_VERSION": "5.0",
                "CODE_SIGN_IDENTITY": "-",
            ])
        ),
    ],
    schemes: [
        .scheme(
            name: "UITestCoverage",
            buildAction: .buildAction(targets: ["Greeter", "GreeterUITests"]),
            // No code coverage option: see the app's OTHER_SWIFT_FLAGS above.
            testAction: .targets(["GreeterUITests"])
        ),
    ]
)
