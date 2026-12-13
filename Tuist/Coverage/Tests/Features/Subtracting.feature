# Role: the BEFORE of optimization 4, a redundancy warning on purpose.
# Shows: the first and last scenarios subtract a smaller number from a larger one, so they run the
# same code. The last is redundant: 1 of the 3 scenarios, so the feature's redundancy is 33%, at or
# above the warning level of 30% and below the error level of 40%. The Feature line, the last
# scenario and each When step that repeats another get a warning.
# Fix: Subtracting-optimized.feature removes the last scenario.

Feature: Subtracting
  The calculator subtracts whole numbers.

  Background:
    Given a calculator

  Scenario: Subtracting a smaller number
    When I subtract 3 from 5
    Then the display shows "2"

  Scenario: Subtracting a larger number
    When I subtract 5 from 3
    Then the display shows "minus 2"

  Scenario: Subtracting another smaller number
    When I subtract 4 from 10
    Then the display shows "6"
