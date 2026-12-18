# Coverage

Score the code coverage and redundancy of each feature. A macOS unit test bundle runs fourteen feature files against a framework. CucumberSwift scores how much of the framework's code each feature's scenarios run, and what share of the scenarios add no coverage of their own.

## Overview

| | |
|---|---|
| Platform | macOS |
| Test target | A unit test bundle, `CoverageTests`, with a macOS 14.0 deployment target, built in Swift 6 language mode, and the `Calculator` framework that it tests |
| Xcode | 16.3 or later to run the tests, 26.3 to generate the project, and 26 or later to see the warnings in the feature files |
| CucumberSwift | 6.10.0 or later |
| Source | [`Tuist/Coverage`](https://github.com/cucumberswift/CucumberSwiftSample/tree/main/Tuist/Coverage) |
| README | [Coverage's README](https://github.com/cucumberswift/CucumberSwiftSample/blob/main/Tuist/Coverage/README.md) |

### Scoring the features

The sample has seven pairs of feature files, and each first file raises one kind of issue. Its `-optimized` version raises none:

| Feature file | Issue |
|---|---|
| `Dividing.feature` | A coverage warning, 78%, at or below 80% |
| `Classifying.feature` | A coverage error, 58%, at or below 60% |
| `Adding.feature` | A redundancy error, 50%, at or above 40%, and a warning on each redundant scenario and step |
| `Subtracting.feature` | A redundancy warning, 33%, at or above 30%, and a warning on the redundant scenario and steps |
| `Showing.feature` | A coverage warning on a Rule, 78%, at or below 80% |
| `Decimals.feature` | A redundant step warning on each `Given` step that sets the decimal places |
| `Doubling.feature` | A redundant step warning on each `When` step |

CucumberSwift records each feature's coverage and redundancy issues in two tests of its own, `Coverage` and `Redundancy`. They run after the feature's scenarios, in a suite named after the feature, such as `Adding › Coverage scores`. The errors fail Classifying's `Coverage` test and Adding's `Redundancy` test on purpose, and every scenario passes. Xcode shows the warnings in purple and the errors in red, as it shows every issue that a test records.

`Project.swift` builds the `Calculator` framework with code coverage. It depends on CucumberSwift 6.10.0 or later. Its scheme sets `CUCUMBER_COVERAGE_ERROR_LEVEL` to 60% and `CUCUMBER_REDUNDANCY_ERROR_LEVEL` to 40%, which turn on the errors, and `CUCUMBER_COVERAGE_PATH` to the folder for each scenario's coverage file.

### Running the sample

Run it from the repository root, with mise. Generating the project needs Xcode 26.3, and running the tests needs Xcode 16.3 or later:

```bash
mise install
mise run generate
open Tuist/Coverage/Coverage.xcodeproj
```

Press ⌘U, then open each feature file in `Tests/Features`. Classifying's and Adding's `Coverage scores` suites fail on purpose with the errors. From the command line, `mise run test Coverage` generates the project and runs its tests, and checks that the summaries and issues that CucumberSwift prints are the lines in `expected-output.txt`.

To test with Xcode 16.3 and generate with Xcode 26.3, as our GitHub Actions CI workflow does, select the first with `DEVELOPER_DIR` and name the second in `TUIST_DEVELOPER_DIR`:

```bash
DEVELOPER_DIR=/Applications/Xcode_16.3.app/Contents/Developer \
TUIST_DEVELOPER_DIR=/Applications/Xcode_26.3.app/Contents/Developer \
mise run test Coverage
```

### Raising the coverage

`Dividing.feature` has a coverage warning. No scenario divides by zero, so its only scenario runs 7 of the 9 regions in the functions it enters. That is 78%, at or below the warning level of 80%. `Dividing-optimized.feature` adds a scenario that divides by zero, and the 2 scenarios run 12 of 13 regions, or 92%.

`Classifying.feature` has a coverage error. Its only scenario classifies a number, so it runs 7 of the 12 regions in the functions it enters, and 5 regions of `classify(_:)` stay unrun. That is 58%, at or below the error level of 60%, so the feature fails on purpose. `Classifying-optimized.feature` classifies a number for each of the 6 cases in a Scenario Outline, and the coverage is 100%.

### Removing redundant scenarios

`Adding.feature` has a redundancy error. Three scenarios add positive numbers through `add`, which has no branches, so they run the same code. The second and third are redundant: 2 of the 4 scenarios, or 50%, at or above the error level of 40%, so the feature fails on purpose. Each redundant scenario gets a warning that it adds no coverage of its own. In `Subtracting.feature`, the last scenario subtracts a smaller number from a larger one as the first does, so it is redundant: 1 of 3 scenarios, or 33%, below the error level, so the feature only warns. `Subtracting-optimized.feature` removes it. `Adding-optimized.feature` writes the positive numbers as one Scenario Outline, whose examples count as one scenario, and the redundancy is 0%.

### Scoring each Rule

CucumberSwift scores the scenarios of a feature that are outside a Rule as the feature, and each Rule on its own, under the name "Feature › Rule". `Showing.feature` has a scenario outside a Rule and two Rules with a scenario each. The second Rule's scenario divides 6 by 2, so it runs 7 of 9 regions, or 78%, and only that Rule gets a warning, on its `Rule:` line. `Showing-optimized.feature` adds a scenario that divides by zero to that Rule, and its coverage rises to 92%.

### Moving repeated steps to the Background

A step is redundant when other scenarios run its code in the same way, and CucumberSwift warns about it at or above 50%. In `Decimals.feature`, both scenarios start with `Given the display rounds to 2 decimal places`, so each step repeats all the code of the other. In `Doubling.feature`, `When I double 6` and `When I triple 6` have different text, but each keys in the 6 first, so each repeats 80% of the other's code. Each warning suggests moving the step to the Background. The optimized features set the decimal places and key in the number in the Background, and CucumberSwift leaves the Background's code out of the redundancy.

### Learning more

The README shows the scores that CucumberSwift prints and the files it writes. [Measuring code coverage](https://cucumberswift.org/CucumberSwift/documentation/cucumberswift/measuring-code-coverage) in CucumberSwift's documentation describes the scores, the levels you can set and the limits.
