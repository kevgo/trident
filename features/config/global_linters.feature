Feature: custom lints

  Background:
    Given a file "run-that-app" with content
      """
      delete-empty-folders 0.0.2
      ruff 0.15.16
      shellcheck 0.11.0
      shfmt 3.14.1
      """

  @unix
  Scenario: custom lint passes
    Given a file "trident.json" with unix newlines
      """
      {
        "applications": {
          "biome": { "enabled": false }
        },
        "global-lints": [
          { "command": "lints/one.sh" },
          {
            "name": "list all files",
            "command": "find . | sort | xargs echo"
          }
        ]
      }
      """
    And an executable file "lints/one.sh" with content
      """
      #!/usr/bin/env bash
      echo "custom lint is running"
      """
    When executing "trident lint --show=output"
    Then it prints to STDERR
      """
      1 Shell
      running 3 tasks
      """
    And it prints the block
      """
      lint all (lints/one.sh)
      custom lint is running
      """
    And it prints the block
      """
      lint all (list all files)
      . ./lints ./lints/one.sh ./run-that-app ./trident.json
      """
    And the exit code is 0
    And it runs the Git commands
      """
      git rev-parse --is-inside-work-tree
      """

  @windows
  Scenario: custom lint passes
    Given a file "trident.json" with unix newlines
      """
      {
        "applications": {
          "biome": { "enabled": false }
        },
        "global-lints": [
          { "command": "lints/one.sh" },
          {
            "name": "list all files",
            "command": "find . | sort | xargs echo"
          }
        ]
      }
      """
    And an executable file "lints/one.sh" with content
      """
      #!/usr/bin/env bash
      echo "custom lint is running"
      """
    When executing "trident lint --show=output"
    Then it prints to STDERR
      """
      running 2 tasks
      """
    And it prints the block
      """
      lint all (lints/one.sh)
      custom lint is running
      """
    And it prints the block
      """
      lint all (list all files)
      . ./lints ./lints/one.sh ./run-that-app ./trident.json
      """
    And the exit code is 0
    And it runs the Git commands
      """
      git rev-parse --is-inside-work-tree
      """

  @unix
  Scenario: custom lint fails
    Given a file "trident.json" with unix newlines
      """
      {
        "applications": {
          "biome": { "enabled": false }
        },
        "global-lints": [
          { "command": "lints/fail.sh" }
        ]
      }
      """
    And an executable file "lints/fail.sh" with content
      """
      #!/usr/bin/env bash
      echo "custom lint failed"
      exit 4
      """
    When executing "trident lint --show=output"
    Then it prints to STDERR
      """
      1 Shell
      running 2 tasks
      """
    And it prints the block
      """
      lint all (lints/fail.sh)
      custom lint failed
      """
    And the exit code is 4
    And it runs the Git commands
      """
      git rev-parse --is-inside-work-tree
      """

  @windows
  Scenario: custom lint fails
    Given a file "trident.json" with unix newlines
      """
      {
        "applications": {
          "biome": { "enabled": false }
        },
        "global-lints": [
          { "command": "lints/fail.sh" }
        ]
      }
      """
    And an executable file "lints/fail.sh" with content
      """
      #!/usr/bin/env bash
      echo "custom lint failed"
      exit 4
      """
    When executing "trident lint --show=output"
    Then it prints to STDERR
      """
      running 1 tasks
      """
    And it prints the block
      """
      lint all (lints/fail.sh)
      custom lint failed
      """
    And the exit code is 4
    And it runs the Git commands
      """
      git rev-parse --is-inside-work-tree
      """
