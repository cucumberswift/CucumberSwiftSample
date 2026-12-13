# Coverage

The Coverage sample shows CucumberSwift's code coverage and redundancy scores for each feature. A
macOS unit test bundle runs feature files against one framework, `Calculator`. Each feature file
raises one issue on purpose, and an optimized version next to it raises none.

**CucumberSwift version:** 6.10.0 or later. CucumberSwift only warns about coverage by default, so the
scheme sets the error levels. 6.10.0 scores each Rule of a feature.

[Coverage in the documentation](https://cucumberswift.org/CucumberSwiftSample/documentation/cucumberswiftsample/coverage/) says what it shows, its platform and test target, and the Xcode and CucumberSwift it needs.

## Feature files

The sample has seven pairs of feature files in `Tests/Features`. The first file of each pair raises an
issue, and its `-optimized` version raises none:

| Feature file | Issue | Optimized version |
|---|---|---|
| `Dividing.feature` | A coverage warning: 78%, at or below 80% | Adds a scenario that divides by zero: 92% |
| `Classifying.feature` | A coverage error: 58%, at or below 60% | Classifies a number for each case of `classify(_:)`: 100% |
| `Adding.feature` | A redundancy error: 50%, at or above 40% | Adds the positive numbers in one Scenario Outline: 0% |
| `Subtracting.feature` | A redundancy warning: 33%, at or above 30% | Removes the redundant scenario: 0% |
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

You need Xcode 16.3 or later and [mise](https://mise.jdx.dev), which installs the version of
[Tuist](https://tuist.dev) this repository pins. From the repository root:

```bash
mise install
mise run generate
open Tuist/Coverage/Coverage.xcodeproj
```

Press ⌘U to run the tests, then open each feature file in `Tests/Features`. Classifying's and
Adding's `Coverage scores` suites fail on purpose with the errors.

From the command line, `mise run test Coverage` generates the project and runs its tests. It fails
unless those are the only failures. It also checks that the summary and each warning and error that
CucumberSwift prints are exactly the lines in `expected-output.txt`, percentages included, and the
redundant steps listed in this README. After a change on purpose, `UPDATE_EXPECTED_OUTPUT=1 mise run
test Coverage` rewrites that file, and the diff shows what changed. CucumberSwift 6.10.0 prints the errors but not the warnings, so a run against it
compares the summaries and errors, and a run against CucumberSwift's main branch compares the
warnings too.

## Read the scores

CucumberSwift prints each feature's scores when the feature finishes. The first line is the
feature's summary. Each scenario's line gives its share of the coverage, the regions that no other
scenario ran, and its time:

```
CucumberSwift coverage: Subtracting: 100% of the code its scenarios ran (7 of 7 regions in 5 functions), 17% of all measured code, redundancy 33%, about 0.04 s of 0.11 s in redundant scenarios
    Share  Own regions      Time  Scenario
      31%            0     0.04s  Subtracting a smaller number (line 14)
      38%            1     0.04s  Subtracting a larger number (line 18)
      31%            0     0.04s  Subtracting another smaller number (line 22, adds no coverage of its own)
```

CucumberSwift prints each warning and error at its line of the feature file, as a compiler does, so
Xcode shows it there. A coverage issue is on the `Feature:` line, and names the functions whose
code no scenario ran:

```
Dividing.feature:6: warning: Feature coverage 78%: its scenarios ran 7 of the 9 regions in the 5 functions they entered (error at or below 60%, warning at or below 80%). Not run: Calculator.divide(_: Int, by: Int), 1 region, entered by the scenario at line 12; Display.text(for: Int), 1 region, entered by the scenario at line 12.
```

The times in these lines vary from run to run, and the region counts can differ with the Xcode
version, because the compiler counts the regions. `expected-output.txt` has no times.

### Raise the coverage

`Dividing.feature` has a coverage warning. Its only scenario divides 6 by 2, so it runs 7 of the 9
regions in the functions it enters. That is 78%, at or below the warning level of 80%. The warning
names the code that no scenario ran, the error branch of `Calculator.divide(_:by:)` and the negative
branch of `Display.text(for:)`. The summary:

```
CucumberSwift coverage: Dividing: 78% of the code its scenarios ran (7 of 9 regions in 5 functions), 17% of all measured code, redundancy 0%
    Share  Own regions      Time  Scenario
      78%            7     0.03s  Dividing two numbers (line 12)
```

`Dividing-optimized.feature` adds a scenario that divides by zero:

```gherkin
Scenario: Dividing by zero
  When I divide 6 by 0
  Then the display shows "You can't divide by zero"
```

The 2 scenarios run 12 of 13 regions, or 92%, so the warning goes away:

```
CucumberSwift coverage: Dividing, optimized: 92% of the code its scenarios ran (12 of 13 regions in 6 functions), 29% of all measured code, redundancy 0%
    Share  Own regions      Time  Scenario
      38%            3     0.05s  Dividing two numbers (line 11)
      54%            5     0.03s  Dividing by zero (line 15)
```

`Classifying.feature` has a coverage error. Its only scenario classifies 7, so it runs 7 of the 12
regions in the functions it enters, and 5 regions of `classify(_:)` stay unrun. That is 58%, at or
below the error level of 60%, so the feature fails on purpose.

`Classifying-optimized.feature` classifies a number for each of the six cases, in a Scenario Outline:

```gherkin
Scenario Outline: Classifying a number
  When I classify <number>
  Then the display shows "<name>"

  Examples:
    | number | name     |
    | -5     | negative |
    | 0      | zero     |
    | 7      | small    |
    | 42     | medium   |
    | 512    | large    |
    | 1000   | huge     |
```

The examples run all 12 regions, so the coverage is 100%.

### Score each Rule

A feature's scenarios outside a Rule are scored as the feature, and each `Rule:` is scored on its
own, under the name "Feature › Rule". `Showing.feature` has a scenario outside a Rule, and two Rules
with a scenario each:

```
CucumberSwift coverage: Showing: 86% of the code its scenarios ran (6 of 7 regions in 5 functions), 15% of all measured code, redundancy 0%
CucumberSwift coverage: Showing › A negative result shows the word minus: 86% of the code its scenarios ran (6 of 7 regions in 5 functions), 15% of all measured code, redundancy 0%
CucumberSwift coverage: Showing › A quotient shows its whole number: 78% of the code its scenarios ran (7 of 9 regions in 5 functions), 17% of all measured code, redundancy 0%
```

The second Rule's scenario divides 6 by 2, so only that Rule gets a warning, on its `Rule:` line:

```
Showing.feature:24: warning: Rule coverage 78%: its scenarios ran 7 of the 9 regions in the 5 functions they entered (error at or below 60%, warning at or below 80%). Not run: Calculator.divide(_: Int, by: Int), 1 region, entered by the scenario at line 26; Display.text(for: Int), 1 region, entered by the scenario at line 26.
```

`Showing-optimized.feature` adds a scenario that divides by zero to that Rule, and the Rule's
coverage rises to 92%.

### Remove redundant scenarios

A scenario is redundant when other scenarios run all the code it runs after the Background. A
feature's redundancy is the share of its scenarios that are redundant.

`Adding.feature` has a redundancy error. Three scenarios add positive numbers, and `add` has no
branches, so they run the same code. The second and third are redundant: 2 of the 4 scenarios, or
50%, at or above the error level of 40% that the scheme sets. The feature fails on purpose. Each
redundant scenario gets a warning that it adds no coverage of its own, and the three `When` steps that
add positive numbers get a redundant step warning.

`Subtracting.feature` has a redundancy warning. Its first and last scenarios subtract a smaller
number from a larger one, so they run the same code. The last is redundant: 1 of the three scenarios,
or 33%, at or above the warning level of 30% and below the error level of 40%. The redundant
scenario gets a warning that it adds no coverage of its own, and the two `When` steps get a redundant
step warning. `Subtracting-optimized.feature` removes the last scenario, and the redundancy is 0%.

`Adding-optimized.feature` adds the positive numbers in one Scenario Outline. A Scenario Outline's
examples count as one scenario, so the redundancy is 0%:

```gherkin
Scenario Outline: Adding positive numbers
  When I add <first> and <second>
  Then the display shows "<sum>"

  Examples:
    | first | second | sum |
    | 2     | 3      | 5   |
    | 4     | 4      | 8   |
    | 1     | 1      | 2   |
```

### Move shared steps to the Background

A step is redundant when other scenarios run its code in exactly the same way. A step needs a
redundant step warning only at or above 50%.

`Decimals.feature` has two scenarios that start with the same `Given` step. The second step repeats
all the code of the first, so each gets a warning that suggests moving it to the Background:

```gherkin
Scenario: Dividing one by three
  Given the display rounds to 2 decimal places
  When I get the quotient of 1 and 3
  Then the display shows "0.33"

Scenario: Dividing minus one by three
  Given the display rounds to 2 decimal places
  When I get the quotient of -1 and 3
  Then the display shows "minus 0.33"
```

`Decimals-optimized.feature` sets the decimal places once, in the Background. CucumberSwift leaves
the Background's code out of the redundancy, so no step gets a warning.

`Doubling.feature` is the sample's example of two steps with different text that repeat the same
code. It has two scenarios whose `When` steps have different text, but each step keys in the
number 6 before it works on it:

```gherkin
Scenario: Doubling a number
  When I double 6
  Then the display shows "12"

Scenario: Tripling a number
  When I triple 6
  Then the display shows "18"
```

Keying in the number is most of each step's code, so each `When` step repeats 80% of the other's
code and gets a warning:

```
Doubling.feature:15: warning: Redundant step. 80% of the code in this step is repeated by the step at line 19. Consider moving it to the Background.
Doubling.feature:19: warning: Redundant step. 80% of the code in this step is repeated by the step at line 15. Consider moving it to the Background.
```

`Doubling-optimized.feature` keys in the number in a Background step, and its `When` steps are
`I double it` and `I triple it`:

```gherkin
Background:
  Given a calculator
  And the number 6 is entered
```

Both versions score 90% coverage and 0% redundancy, and the optimized one has no redundant step
warning:

```
CucumberSwift coverage: Doubling: 90% of the code its scenarios ran (9 of 10 regions in 6 functions), 22% of all measured code, redundancy 0%
CucumberSwift coverage: Doubling, optimized: 90% of the code its scenarios ran (9 of 10 regions in 6 functions), 22% of all measured code, redundancy 0%
```

## Coverage files

Each run also writes a folder, `coverage/run-<id>`, next to `Project.swift`. The folder contains a
`manifest.json` with each feature's scores, and a `.profraw` file for each scenario and each
binary built with code coverage:

```
coverage/run-76878CDE-327A-48E6-AA67-0AC79255D386/
    manifest.json
    S0001-L18-Calculator.profraw
    S0001-L18-CoverageTests.profraw
    …
```

A file's name starts with the scenario's position in the run and its line in the feature file.
Each file contains the coverage of one scenario only, for `llvm-cov` or a coverage report of your
own.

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

## Learn more

CucumberSwift's documentation goes further:

- [Measuring code coverage](https://cucumberswift.org/CucumberSwift/documentation/cucumberswift/measuring-code-coverage)
  describes the scores, the levels you can set, the code CucumberSwift measures, and the limits.
- [GettingStarted](../GettingStarted/README.md), the smallest working setup.
