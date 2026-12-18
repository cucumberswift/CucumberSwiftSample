# Coverage

The Coverage sample shows CucumberSwift's code coverage and redundancy scores for each feature. A
macOS unit test bundle runs feature files against one framework, `Calculator`. Each feature file
raises one kind of issue on purpose, and an optimized version next to it raises none.

**CucumberSwift version:** 6.10.0 or later. CucumberSwift only warns about coverage by default, so the
scheme sets the error levels. 6.10.0 scores each Rule of a feature.

[Coverage in the documentation](https://cucumberswift.org/CucumberSwiftSample/documentation/cucumberswiftsample/coverage/) says what it shows, its platform and test target, and the Xcode and CucumberSwift it needs.

## Feature files

The sample has seven pairs of feature files in `Tests/Features`. The first file of each pair raises one kind of
issue, and its `-optimized` version raises none:

| Feature file | Issue | Optimized version |
|---|---|---|
| `Dividing.feature` | A coverage warning: 78%, at or below 80% | Adds a scenario that divides by zero: 92% |
| `Classifying.feature` | A coverage error: 58%, at or below 60% | Classifies a number for each case of `classify(_:)`: 100% |
| `Adding.feature` | A redundancy error: 50%, at or above 40%, and a warning on each redundant scenario and step | Adds the positive numbers in one Scenario Outline: 0% |
| `Subtracting.feature` | A redundancy warning: 33%, at or above 30%, and a warning on the redundant scenario and steps | Removes the redundant scenario: 0% |
| `Showing.feature` | A coverage warning on the Rule `A quotient shows its whole number`: 78%, at or below 80% | Adds a scenario that divides by zero to the Rule: 92% |
| `Decimals.feature` | A redundant step warning on each `Given` step that sets the decimal places | Sets the decimal places in the Background: no warnings |
| `Doubling.feature` | A redundant step warning on each `When` step | Keys in the number in the Background: no warnings |

The scenarios test one framework. `Sources/Calculator` adds, subtracts, divides and classifies numbers, rounds
a quotient to the decimal places that its display shows, and doubles and triples a number that a
scenario keys in.

CucumberSwift records each feature's issues in two tests of its own, `Coverage` and `Redundancy`. They
run after the feature's scenarios, in a suite named after the feature, such as
`Adding › Coverage scores`. The errors fail Classifying's `Coverage` test and Adding's `Redundancy`
test on purpose. Every scenario passes.

`Project.swift` builds `Calculator` with code coverage, and CucumberSwift measures coverage
whenever the tests are built with it. It depends on CucumberSwift 6.10.0 or later. The scheme sets three environment variables:

- `CUCUMBER_COVERAGE_ERROR_LEVEL` sets the coverage error level to 60%. It is off by default.
- `CUCUMBER_REDUNDANCY_ERROR_LEVEL` sets the redundancy's error level to 40%. It is off by default.
- `CUCUMBER_COVERAGE_PATH` sets the folder for each scenario's coverage file.

## Run it

You need [mise](https://mise.jdx.dev), which installs the version of [Tuist](https://tuist.dev) this
repository pins. Generating the projects needs Xcode 26.3, the Xcode that our GitHub Actions CI workflow uses
for generation. Running the tests needs Xcode 16.3 or later. From the repository root:

```bash
mise install
mise run generate
open Tuist/Coverage/Coverage.xcodeproj
```

Press ⌘U to run the tests, then open each feature file in `Tests/Features`. Classifying's and
Adding's `Coverage scores` suites fail on purpose with the errors.

From the command line, `mise run test Coverage` generates the project and runs its tests. It fails
unless those are the only failures. It also checks that the manifest lists the expected number of
scenarios for each feature, that the summary and each warning and error that CucumberSwift prints
are exactly the lines in `expected-output.txt`, percentages included, and that the redundant steps
are the ones in `expected_steps` in `scripts/test-sample.sh`: the steps in Adding and Subtracting
that suggest a Scenario Outline, and the steps of Decimals and Doubling that this README describes.
CucumberSwift 6.10.0 prints the errors but not the warnings. The path that you give CucumberSwift
decides what the check compares. Without `CUCUMBER_SWIFT_PATH`, it compares the summaries and
errors. With it, it compares the warnings too, so point it at a checkout that prints them, such as
CucumberSwift's main branch. Our CI sets it only on the main leg.

To test with Xcode 16.3 and generate with Xcode 26.3, as our CI does, select the first with
`DEVELOPER_DIR` and name the second in `TUIST_DEVELOPER_DIR`:

```bash
DEVELOPER_DIR=/Applications/Xcode_16.3.app/Contents/Developer \
TUIST_DEVELOPER_DIR=/Applications/Xcode_26.3.app/Contents/Developer \
mise run test Coverage
```

To build against a checkout of CucumberSwift of your own, set `CUCUMBER_SWIFT_PATH` to its absolute
path, as the repository README describes:

```bash
CUCUMBER_SWIFT_PATH=~/src/CucumberSwift mise run generate
```

To run `tuist generate` in this folder instead, name the variable `TUIST_CUCUMBER_SWIFT_PATH`.

Update the counts in `expected_scenarios`, the steps in `expected_steps`, and the number of
scenarios that add no coverage of their own (`adds_nothing`) in `scripts/test-sample.sh` first after
a change on purpose, because the check fails on them before it writes the file. Then this command
rewrites `expected-output.txt`, and the diff shows what changed. Set the path in the same command,
because the update needs a checkout of CucumberSwift's main branch to keep the warnings:

```bash
CUCUMBER_SWIFT_PATH=~/src/CucumberSwift UPDATE_EXPECTED_OUTPUT=1 mise run test Coverage
```

## Check the feature files as you build

`Project.swift` adds CucumberSwift's `CucumberSwiftLint` plugin to the test target, so each
build checks the feature files and shows each problem as a warning at its line. It has no
warnings for this sample. Keep it on for a build server too, with `-skipPackagePluginValidation`: see
[GettingStarted](../GettingStarted/README.md#check-the-feature-files-as-you-build).

## Turn it on in your own project

CucumberSwift 6.8.1 measures coverage whenever you build the test target with code coverage. In
Xcode, turn on the **Code Coverage** option of the scheme or test plan. In a Swift package, run:

```bash
swift test --enable-code-coverage
```

The levels have defaults, and each one has an environment variable and a static variable on
`Cucumber`, such as `CUCUMBER_REDUNDANCY_ERROR_LEVEL` and `Cucumber.redundancyErrorLevel`. In the
scheme, Xcode expands `$(PROJECT_DIR)` in an environment variable only when the scheme expands
variables based on a target, as `Project.swift` sets it with `expandVariableFromTarget`.

## Copy it into a project of your own

Copy this folder and the repository's `.mise.toml`. In the copy, run `mise install` to get the
pinned version of Tuist, and `tuist generate` to create the Xcode project. Press ⌘U to run the
tests. The `mise run test Coverage` command and `UPDATE_EXPECTED_OUTPUT=1` belong to this
repository's tasks and scripts, so they do not work in a copy unless you copy those too.

## Learn more

CucumberSwift's documentation goes further:

- [Measuring code coverage](https://cucumberswift.org/CucumberSwift/documentation/cucumberswift/measuring-code-coverage)
  describes the scores, the levels you can set, the code CucumberSwift measures, and the limits.
- [GettingStarted](../GettingStarted/README.md), the smallest working setup.
