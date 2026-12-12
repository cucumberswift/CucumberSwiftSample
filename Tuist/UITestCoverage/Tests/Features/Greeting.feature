Feature: Greeting
  The app greets the name that a user types. The scenarios run in the test process, and the app runs in another one.

  Background:
    Given the greeter app is running

  Scenario: Greet someone by name
    When I greet "Ann"
    Then the reply is "Hello, Ann!"

  Scenario: Greet someone else
    When I greet "Bob"
    Then the reply is "Hello, Bob!"

  Scenario: Greet a professor
    When I greet "Prof Smith"
    Then the reply is "Hello, professor!"

  Scenario: Greet a doctor
    When I greet "Dr Who"
    Then the reply is "Hello, doctor!"
