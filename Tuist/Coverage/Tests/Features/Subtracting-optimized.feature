# Role: the AFTER of optimization 4: remove the redundant scenario.
# Shows: the 2 scenarios left run the same code as the 3 did, so the redundancy is 0%.

Feature: Subtracting, optimized
  The calculator subtracts whole numbers.

  Background:
    Given a calculator

  Scenario: Subtracting a smaller number
    When I subtract 3 from 5
    Then the display shows "2"

  Scenario: Subtracting a larger number
    When I subtract 5 from 3
    Then the display shows "minus 2"
