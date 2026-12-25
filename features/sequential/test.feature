Feature: run tests sequentially

  Background:
    Given a file "trident.json" with unix newlines
      """
      {
        "global-test": [
          { "name": "slow", "command": "sleep 0.3 && echo slow done" },
          { "name": "fast", "command": "echo fast done" }
        ]
      }
      """

  Scenario: without --sequential
    When executing "trident test --show=verbose"
    Then it prints to STDERR
      """
      running 2 tasks
      """
    And it prints the lines matching
      """
      test all \(fast\)
      sh(\.exe)? -c 'echo fast done'$
      fast done
      test all \(slow\)
      sh(\.exe)? -c 'sleep 0.3 && echo slow done'$
      slow done
      """
    And the exit code is 0
    And it runs no Git commands

  Scenario: with --sequential
    When executing "trident test --sequential --show=verbose"
    Then it prints to STDERR
      """
      running 2 tasks
      """
    And it prints the lines matching
      """
      test all \(slow\)
      sh(\.exe)? -c 'sleep 0.3 && echo slow done'$
      slow done
      test all \(fast\)
      sh(\.exe)? -c 'echo fast done'$
      fast done
      """
    And the exit code is 0
    And it runs no Git commands
