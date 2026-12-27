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
  Scenario: custom lint passes on Unix
    Given a file "trident.json" with unix newlines
      """
      {
        "applications": {
          "biome": { "enabled": false }
        },
        "global-lint": [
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
    When executing "trident lint --show=verbose"
    Then it prints this regex to STDERR
      """
      (1 Shell\n)?running [23] tasks
      """
    And it prints the lines matching
      """
      lint all \(lints/one.sh\)
      sh(\.exe)? -c lints/one.sh$
      custom lint is running
      """
    And it prints the lines matching
      """
      lint all \(list all files\)
      sh(\.exe)? -c 'find . \| sort \| xargs echo'$
      . ./lints ./lints/one.sh ./run-that-app ./trident.json
      """
    And it prints the lines matching
      """
      lint Shell \(ShellCheck\)
      shellcheck(\.exe)? "?lints[/\\]+one.sh"?$
      """
    And the exit code is 0
    And it runs the Git commands
      """
      git rev-parse --is-inside-work-tree
      """

  @windows
  Scenario: custom lint passes on Windows
    Given a file "trident.json" with unix newlines
      """
      {
        "applications": {
          "biome": { "enabled": false }
        },
        "global-lint": [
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
    When executing "trident lint --show=verbose"
    Then it prints this regex to STDERR
      """
      (1 Shell\n)?running [23] tasks
      """
    And it prints the lines matching
      """
      lint all \(lints/one.sh\)
      sh(\.exe)? -c lints/one.sh$
      custom lint is running
      """
    And it prints the lines matching
      """
      lint all \(list all files\)
      sh(\.exe)? -c 'find . \| sort \| xargs echo'$
      . ./lints ./lints/one.sh ./run-that-app ./trident.json
      """
    And it prints the lines matching
      """
      lint Shell \(ShellCheck\)
      shellcheck(\.exe)? '?lints[/\\]one.sh'?$
      """
    And the exit code is 0
    And it runs the Git commands
      """
      git rev-parse --is-inside-work-tree
      """

  @unix
  Scenario: custom lint fails on Unix
    Given a file "trident.json" with unix newlines
      """
      {
        "applications": {
          "biome": { "enabled": false }
        },
        "global-lint": [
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
    When executing "trident lint --show=verbose"
    Then it prints this regex to STDERR
      """
      (1 Shell\n)?running [12] tasks
      """
    And it prints the lines matching
      """
      lint all \(lints/fail.sh\)
      sh(\.exe)? -c lints/fail.sh$
      custom lint failed
      """
    And it prints the lines matching
      """
      lint Shell \(ShellCheck\)
      shellcheck(\.exe)? "?lints[/\\]+fail.sh"?$
      """
    And the exit code is 4
    And it runs the Git commands
      """
      git rev-parse --is-inside-work-tree
      """

  @windows
  Scenario: custom lint fails on Windows
    Given a file "trident.json" with unix newlines
      """
      {
        "applications": {
          "biome": { "enabled": false }
        },
        "global-lint": [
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
    When executing "trident lint --show=verbose"
    Then it prints this regex to STDERR
      """
      (1 Shell\n)?running [12] tasks
      """
    And it prints the lines matching
      """
      lint all \(lints/fail.sh\)
      sh(\.exe)? -c lints/fail.sh$
      custom lint failed
      """
    And it prints the lines matching
      """
      lint Shell \(ShellCheck\)
      shellcheck(\.exe)? '?lints[/\\]fail.sh'?$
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
    When executing "trident pitstop --show=verbose"
    Then it prints to STDERR
      """
      running 2 tasks
      """
    And it prints the lines matching
      """
      fix all \(delete empty folders\)
      delete-empty-folders(\.exe)?$
      lint all \(git diff HEAD --check\)
      ^git diff HEAD --check$
      """
    And the exit code is 0
    And it runs the Git commands
      """
      git rev-parse --is-inside-work-tree
      git status --porcelain=v1 -z --no-renames --untracked-files=all
      git diff HEAD --check
      """
