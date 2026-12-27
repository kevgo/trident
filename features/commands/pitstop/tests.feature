Feature: pitstop --test runs selected tests

  Background:
    Given a file "run-that-app" with content
      """
      delete-empty-folders 0.0.2
      ruff 0.15.16
      shellcheck 0.11.0
      shfmt 3.14.1
      """

  Scenario: without --test, configured tests do not run
    Given a file "trident.json" with unix newlines
      """
      {
        "applications": {
          "biome": { "enabled": false }
        },
        "global-test": [
          { "name": "unit", "command": "echo running unit tests" },
          { "name": "cuke", "command": "echo running cuke tests" }
        ]
      }
      """
    When executing "trident pitstop --show=verbose"
    Then it prints to STDERR
      """
      running 1 tasks
      """
    And it prints the lines matching
      """
      fix all \(delete empty folders\)
      delete-empty-folders(\.exe)?$
      """
    And it does not print
      """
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

  Scenario: commands.pitstop.test runs those tests by default
    Given a file "trident.json" with unix newlines
      """
      {
        "applications": {
          "biome": { "enabled": false }
        },
        "global-test": [
          { "name": "unit", "command": "echo running unit tests" },
          { "name": "cuke", "command": "echo running cuke tests" }
        ],
        "commands": {
          "pitstop": {
            "test": ["unit"]
          }
        }
      }
      """
    When executing "trident pitstop --show=verbose"
    Then it prints to STDERR
      """
      running 2 tasks
      """
    And it prints the lines matching
      """
      fix all \(delete empty folders\)
      delete-empty-folders(\.exe)?$
      test all \(unit\)
      sh(\.exe)? -c 'echo running unit tests'$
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

  Scenario: --test overrides commands.pitstop.test
    Given a file "trident.json" with unix newlines
      """
      {
        "applications": {
          "biome": { "enabled": false }
        },
        "global-test": [
          { "name": "unit", "command": "echo running unit tests" },
          { "name": "cuke", "command": "echo running cuke tests" }
        ],
        "commands": {
          "pitstop": {
            "test": ["unit"]
          }
        }
      }
      """
    When executing "trident pitstop --test=cuke --show=verbose"
    Then it prints to STDERR
      """
      running 2 tasks
      """
    And it prints the lines matching
      """
      fix all \(delete empty folders\)
      delete-empty-folders(\.exe)?$
      test all \(cuke\)
      sh(\.exe)? -c 'echo running cuke tests'$
      running cuke tests
      """
    And it does not print
      """
      running unit tests
      """
    And the exit code is 0
    And it runs the Git commands
      """
      git rev-parse --is-inside-work-tree
      """

  Scenario: --test selects named tests
    Given a file "trident.json" with unix newlines
      """
      {
        "applications": {
          "biome": { "enabled": false }
        },
        "global-test": [
          { "name": "unit", "command": "echo running unit tests" },
          { "name": "cuke", "command": "echo running cuke tests" },
          { "name": "slow", "command": "echo running slow tests" }
        ]
      }
      """
    When executing "trident pitstop --test=unit+cuke --show=verbose"
    Then it prints to STDERR
      """
      running 3 tasks
      """
    And it prints the lines matching
      """
      fix all \(delete empty folders\)
      delete-empty-folders(\.exe)?$
      test all \(unit\)
      sh(\.exe)? -c 'echo running unit tests'$
      running unit tests
      """
    And it prints the lines matching
      """
      test all \(cuke\)
      sh(\.exe)? -c 'echo running cuke tests'$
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

  @unix
  Scenario: test fails on Unix
    Given a file "trident.json" with unix newlines
      """
      {
        "applications": {
          "biome": { "enabled": false }
        },
        "global-test": [
          { "name": "failing", "command": "tests/fail.sh" }
        ]
      }
      """
    And an executable file "tests/fail.sh" with content
      """
      #!/usr/bin/env bash
      echo "custom test failed"
      exit 4
      """
    When executing "trident pitstop --test=failing --show=verbose"
    Then it prints this regex to STDERR
      """
      1 Shell
      running [34] tasks
      """
    And it prints the lines matching
      """
      fix all \(delete empty folders\)
      delete-empty-folders(\.exe)?$
      fix Shell \(shfmt\)
      shfmt(\.exe)? --write "?tests[/\\]+fail.sh"?$
      lint Shell \(ShellCheck\)
      shellcheck(\.exe)? "?tests[/\\]+fail.sh"?$
      test all \(failing\)
      sh(\.exe)? -c tests/fail.sh$
      custom test failed
      """
    And the exit code is 4
    And it runs the Git commands
      """
      git rev-parse --is-inside-work-tree
      """

  @windows
  Scenario: test fails on Windows
    Given a file "trident.json" with unix newlines
      """
      {
        "applications": {
          "biome": { "enabled": false }
        },
        "global-test": [
          { "name": "failing", "command": "tests/fail.sh" }
        ]
      }
      """
    And an executable file "tests/fail.sh" with content
      """
      #!/usr/bin/env bash
      echo "custom test failed"
      exit 4
      """
    When executing "trident pitstop --test=failing --show=verbose"
    Then it prints this regex to STDERR
      """
      1 Shell
      running [34] tasks
      """
    And it prints the lines matching
      """
      fix all \(delete empty folders\)
      delete-empty-folders(\.exe)?$
      fix Shell \(shfmt\)
      shfmt(\.exe)? --write "?tests[/\\]+fail.sh"?$
      test all \(failing\)
      sh(\.exe)? -c tests/fail.sh$
      custom test failed
      """
    And the exit code is 4
    And it runs the Git commands
      """
      git rev-parse --is-inside-work-tree
      """

  Scenario: unknown test name in commands.pitstop.test
    Given a file "trident.json" with unix newlines
      """
      {
        "global-test": [
          { "name": "unit", "command": "echo unit" }
        ],
        "commands": {
          "pitstop": {
            "test": ["missing"]
          }
        }
      }
      """
    When executing "trident pitstop"
    Then it prints nothing to STDERR
    And it prints
      """
      unknown test: missing
      available tests: unit
      """
    And the exit code is 1
    And it runs the Git commands
      """
      git rev-parse --is-inside-work-tree
      """

  Scenario: unknown test name
    Given a file "trident.json" with unix newlines
      """
      {
        "global-test": [
          { "name": "unit", "command": "echo unit" },
          { "name": "cuke", "command": "echo cuke" }
        ]
      }
      """
    When executing "trident pitstop --test=unit+missing"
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
