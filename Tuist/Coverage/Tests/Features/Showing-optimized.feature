# Role: the AFTER of the coverage warning on a Rule: add the scenario that is missing.
# Shows: the second Rule has a scenario that divides by zero, which runs the code that its first
# scenario skips. The Rule's coverage rises above the warning level of 80%, and no Rule gets a warning.

Feature: Showing, optimized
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

    Scenario: Showing the message for dividing by zero
      When I divide 6 by 0
      Then the display shows "You can't divide by zero"
