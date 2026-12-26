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
        "global-test": [
          { "command": "echo test one" },
          { "name": "unit", "command": "echo running unit tests" }
        ]
      }
      """
    And a file "main.py" with content
      """
      print("hello")
      """
    When executing "trident ci --show=verbose"
    Then it prints to STDERR
      """
      1 JSON, 1 Python
      running 8 tasks
      """
    And it prints the lines matching
      """
      fix all \(delete empty folders\)
      delete-empty-folders(\.exe)?$
      fix Python \(Ruff\)
      ruff(\.exe)? check --fix main.py$
      format Python \(Ruff\)
      ruff(\.exe)? format main.py$
      test all \(echo test one\)
      sh(\.exe)? -c 'echo test one'$
      test one
      """
    And it prints the lines matching
      """
      fix JSON \(Biome\)
      biome(\.exe)? format --write trident.json$
      lint JSON \(Biome\)
      biome(\.exe)? lint trident.json$
      test all \(unit\)
      sh(\.exe)? -c 'echo running unit tests'$
      running unit tests
      """
    And it prints the lines matching
      """
      lint Python \(Ruff\)
      ruff(\.exe)? check main.py$
      All checks passed!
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
        "global-test": [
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
    When executing "trident ci --show=verbose"
    Then it prints this regex to STDERR
      """
      1 JSON, 1 Shell
      running [56] tasks
      """
    And it prints the lines matching
      """
      fix all \(delete empty folders\)
      delete-empty-folders(\.exe)?$
      fix Shell \(shfmt\)
      shfmt(\.exe)? --write "?tests[/\\]+fail.sh"?$
      lint Shell \(ShellCheck\)
      shellcheck(\.exe)? "?tests[/\\]+fail.sh"?$
      test all \(failing test\)
      sh(\.exe)? -c tests/fail.sh$
      custom test failed
      """
    And it prints the lines matching
      """
      fix JSON \(Biome\)
      biome(\.exe)? format --write trident.json$
      lint JSON \(Biome\)
      biome(\.exe)? lint trident.json$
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
        "global-test": [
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
    When executing "trident ci --show=verbose"
    Then it prints this regex to STDERR
      """
      1 JSON, 1 Shell
      running [56] tasks
      """
    And it prints the lines matching
      """
      fix all \(delete empty folders\)
      delete-empty-folders(\.exe)?$
      fix Shell \(shfmt\)
      shfmt(\.exe)? --write "?tests[/\\]+fail.sh"?$
      test all \(failing test\)
      sh(\.exe)? -c tests/fail.sh$
      custom test failed
      """
    And it prints the lines matching
      """
      fix JSON \(Biome\)
      biome(\.exe)? format --write trident.json$
      lint JSON \(Biome\)
      biome(\.exe)? lint trident.json$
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
        "global-test": [
          { "name": "unit", "command": "echo running unit tests" },
          { "name": "cuke", "command": "echo running cuke tests" },
          { "name": "slow", "command": "echo running slow tests" }
        ]
      }
      """
    When executing "trident ci --test=unit+cuke --show=verbose"
    Then it prints to STDERR
      """
      1 JSON
      running 5 tasks
      """
    And it prints the lines matching
      """
      fix all \(delete empty folders\)
      delete-empty-folders(\.exe)?$
      fix JSON \(Biome\)
      biome(\.exe)? format --write trident.json$
      lint JSON \(Biome\)
      biome(\.exe)? lint trident.json$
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

  Scenario: commands.ci.test runs those tests by default
    Given a file "trident.json" with unix newlines
      """
      {
        "global-test": [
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
    When executing "trident ci --show=verbose"
    Then it prints to STDERR
      """
      1 JSON
      running 4 tasks
      """
    And it prints the lines matching
      """
      fix all \(delete empty folders\)
      delete-empty-folders(\.exe)?$
      fix JSON \(Biome\)
      biome(\.exe)? format --write trident.json$
      lint JSON \(Biome\)
      biome(\.exe)? lint trident.json$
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
