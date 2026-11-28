Feature: CI runs all fixes, formatters, lints, and tests

  Background:
    Given a file "run-that-app" with content
      """
      biome 2.4.0
      delete-empty-folders 0.0.2
      ruff 0.15.16
      shellcheck 0.11.0
      shfmt 3.14.1
      """

  Scenario:
    Given a file "trident.json" with unix newlines
      """
      {
        "tests": [
          { "command": "echo test one" },
          { "name": "unit", "command": "echo running unit tests" }
        ]
      }
      """
    And a file "main.py" with content
      """
      print("hello")
      """
    When executing "trident ci --show=output"
    Then it prints to STDERR
      """
      1 JSON, 1 Python
      running 8 tasks
      """
    And it prints the block
      """
      test all (echo test one)
      test one
      """
    And it prints the block
      """
      test all (unit)
      running unit tests
      """
    And it prints the block
      """
      lint Python (Ruff)
      All checks passed!
      """
    And the exit code is 0
    And it runs the Git commands
      """
      git rev-parse --is-inside-work-tree
      """

  @unix
  Scenario: test fails
    Given a file "trident.json" with unix newlines
      """
      {
        "tests": [
          { "name": "failing test", "command": "tests/fail.sh" }
        ]
      }
      """
    And an executable file "tests/fail.sh" with content
      """
      #!/usr/bin/env bash
      echo "custom test failed"
      exit 4
      """
    When executing "trident ci --show=output"
    Then it prints to STDERR
      """
      1 JSON, 1 Shell
      running 6 tasks
      """
    And it prints the block
      """
      test all (failing test)
      custom test failed
      """
    And the exit code is 4
    And it runs the Git commands
      """
      git rev-parse --is-inside-work-tree
      """

  @windows
  Scenario: test fails
    Given a file "trident.json" with unix newlines
      """
      {
        "tests": [
          { "name": "failing test", "command": "tests/fail.sh" }
        ]
      }
      """
    And an executable file "tests/fail.sh" with content
      """
      #!/usr/bin/env bash
      echo "custom test failed"
      exit 4
      """
    When executing "trident ci --show=output"
    Then it prints to STDERR
      """
      1 JSON, 1 Shell
      running 5 tasks
      """
    And it prints the block
      """
      test all (failing test)
      custom test failed
      """
    And the exit code is 4
    And it runs the Git commands
      """
      git rev-parse --is-inside-work-tree
      """

  Scenario: --test selects named tests
    Given a file "trident.json" with unix newlines
      """
      {
        "tests": [
          { "name": "unit", "command": "echo running unit tests" },
          { "name": "cuke", "command": "echo running cuke tests" },
          { "name": "slow", "command": "echo running slow tests" }
        ]
      }
      """
    When executing "trident ci --test=unit+cuke --show=output"
    Then it prints to STDERR
      """
      1 JSON
      running 5 tasks
      """
    And it prints the block
      """
      test all (unit)
      running unit tests
      """
    And it prints the block
      """
      test all (cuke)
      running cuke tests
      """
    And it does not print
      """
      running slow tests
      """
    And the exit code is 0
    And it runs the Git commands
      """
      git rev-parse --is-inside-work-tree
      """

  Scenario: commands.ci.test runs those tests by default
    Given a file "trident.json" with unix newlines
      """
      {
        "tests": [
          { "name": "unit", "command": "echo running unit tests" },
          { "name": "cuke", "command": "echo running cuke tests" }
        ],
        "commands": {
          "ci": {
            "test": ["unit"]
          }
        }
      }
      """
    When executing "trident ci --show=output"
    Then it prints to STDERR
      """
      1 JSON
      running 4 tasks
      """
    And it prints the block
      """
      test all (unit)
      running unit tests
      """
    And it does not print
      """
      running cuke tests
      """
    And the exit code is 0
    And it runs the Git commands
      """
      git rev-parse --is-inside-work-tree
      """

  Scenario: unknown test name
    Given a file "trident.json" with unix newlines
      """
      {
        "tests": [
          { "name": "unit", "command": "echo unit" },
          { "name": "cuke", "command": "echo cuke" }
        ]
      }
      """
    When executing "trident ci --test=unit+missing"
    Then it prints nothing to STDERR
    And it prints
      """
      unknown test: missing
      available tests: unit, cuke
      """
    And the exit code is 1
    And it runs the Git commands
      """
      git rev-parse --is-inside-work-tree
      """
