Feature: run tests sequentially

  Background:
    Given a file "trident.json" with unix newlines
      """
      {
        "global-tests": [
          { "name": "slow", "command": "sleep 0.3 && echo slow done" },
          { "name": "fast", "command": "echo fast done" }
        ]
      }
      """

  Scenario: without --sequential
    When executing "trident test --show=output"
    Then it prints to STDERR
      """
      running 2 tasks
      """
    And it prints
      """
      test all (fast)
      fast done
      test all (slow)
      slow done
      """
    And the exit code is 0
    And it runs no Git commands

  Scenario: with --sequential
    When executing "trident test --sequential --show=output"
    Then it prints to STDERR
      """
      running 2 tasks
      """
    And it prints
      """
      test all (slow)
      slow done
      test all (fast)
      fast done
      """
    And the exit code is 0
    And it runs no Git commands
