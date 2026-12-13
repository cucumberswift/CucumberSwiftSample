# Role: the BEFORE of a coverage warning on a Rule, on purpose.
# Shows: CucumberSwift scores the scenarios outside a Rule as "Showing", and each Rule on its own, as
# "Showing › <Rule>". The scenario outside a Rule shows a sum. The first Rule's scenario shows a
# negative sum. The second Rule's scenario divides 6 by 2, which skips the code for dividing by zero,
# so only that Rule gets a coverage warning, on its Rule line.
# Fix: Showing-optimized.feature adds a scenario to the second Rule that divides by zero.

Feature: Showing
  The calculator shows each result as text.

  Background:
    Given a calculator

  Scenario: Showing a sum
    When I add 2 and 3
    Then the display shows "5"

  Rule: A negative result shows the word minus

    Scenario: Showing a negative sum
      When I add -2 and -3
      Then the display shows "minus 5"

  Rule: A quotient shows its whole number

    Scenario: Showing a quotient
      When I divide 6 by 2
      Then the display shows "3"
