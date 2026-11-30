Feature: custom lints

  Background:
    Given a file "run-that-app" with content
      """
      delete-empty-folders 0.0.2
      ruff 0.15.16
      shellcheck 0.11.0
      shfmt 3.14.1
      """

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
    Then it prints this regex to STDERR
      """
      (1 Shell\n)?running [23] tasks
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
    Then it prints this regex to STDERR
      """
      (1 Shell\n)?running [12] tasks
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

  Scenario: deleting an ignored file runs the global tools like any other ignored change
    Given a Git repository
    And a committed file "trident.json" with content
      """
      {
        "ignore-files": ["vendor/"]
      }
      """
    And a committed file "vendor/main.rs" with content
      """
      // committed Rust code in ignored file on main branch
      """
    And I ran "git rm vendor/main.rs"
    When executing "trident pitstop --show=output"
    Then it prints to STDERR
      """
      running 2 tasks
      """
    And it prints the lines
      """
      fix all (delete empty folders)
      """
    And the exit code is 0
    And it runs the Git commands
      """
      git rev-parse --is-inside-work-tree
      git status --porcelain=v1 -z --no-renames --untracked-files=all
      git diff HEAD --check
      """
