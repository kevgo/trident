Feature: custom fixes

  Background:
    Given a file "run-that-app" with content
      """
      biome 2.4.0
      delete-empty-folders 0.0.2
      ruff 0.15.16
      shellcheck 0.11.0
      shfmt 3.14.1
      """

  Scenario: custom fixes run in the order defined
    Given a file "trident.json" with unix newlines
      """
      {
        "global-fix": [
          {
            "name": "my global fix 1",
            "command": "echo global fix 1 running"
          },
          {
            "name": "my global fix 2",
            "command": "echo global fix 2 running"
          }
        ]
      }
      """
    When executing "trident fix --show=verbose"
    Then it prints to STDERR
      """
      1 JSON
      running 4 tasks
      """
    And it prints the lines matching
      """
      fix all \(my global fix 1\)
      sh(\.exe)? -c 'echo global fix 1 running'$
      global fix 1 running
      """
    And it prints the lines matching
      """
      fix all \(my global fix 2\)
      sh(\.exe)? -c 'echo global fix 2 running'$
      global fix 2 running
      """
    And it prints the lines matching
      """
      fix all \(delete empty folders\)
      delete-empty-folders(\.exe)?$
      fix JSON \(Biome\)
      biome(\.exe)? format --write trident.json$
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
      1 JSON(, 1 Shell)?
      running [23] tasks
      """
    And it prints the lines matching
      """
      lint all \(lints/fail.sh\)
      sh(\.exe)? -c lints/fail.sh$
      custom lint failed
      """
    And it prints the lines matching
      """
      lint JSON \(Biome\)
      biome(\.exe)? lint trident.json$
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
      1 JSON(, 1 Shell)?
      running [23] tasks
      """
    And it prints the lines matching
      """
      lint all \(lints/fail.sh\)
      sh(\.exe)? -c lints/fail.sh$
      custom lint failed
      """
    And it prints the lines matching
      """
      lint JSON \(Biome\)
      biome(\.exe)? lint trident.json$
      """
    And the exit code is 4
    And it runs the Git commands
      """
      git rev-parse --is-inside-work-tree
      """
