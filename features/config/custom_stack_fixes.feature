Feature: stack-specific fixes

  Background:
    Given a file "run-that-app" with content
      """
      biome 2.4.0
      delete-empty-folders 0.0.2
      ruff 0.15.16
      """

  Scenario: "additional-fixes" adds custom fixes to the built-in ones for that stack
    Given a file "trident.json" with unix newlines
      """
      {
        "stacks": {
          "python": {
            "fix": {
              "before": [
                { "name": "my fix", "command": "echo MY FIX RAN" }
              ]
            }
          }
        }
      }
      """
    And a file "main.py" with content
      """
      # some Python code
      """
    When executing "trident fix --show=verbose"
    Then it prints to STDERR
      """
      1 JSON, 1 Python
      running 5 tasks
      """
    And it prints the lines matching
      """
      fix all \(delete empty folders\)
      delete-empty-folders(\.exe)?$
      fix Python \(Ruff\)
      ruff(\.exe)? check --fix main.py$
      format Python \(Ruff\)
      ruff(\.exe)? format main.py$
      """
    And it prints the lines matching
      """
      fix Python \(my fix\)
      sh(\.exe)? -c 'echo MY FIX RAN'$
      MY FIX RAN
      """
    And it prints the lines matching
      """
      fix JSON \(Biome\)
      biome(\.exe)? format --write trident.json$
      """
    And the exit code is 0
    And it runs the Git commands
      """
      git rev-parse --is-inside-work-tree
      """

  Scenario: "replace-fixes" replaces the built-in fixes for that stack
    Given a file "trident.json" with unix newlines
      """
      {
        "stacks": {
          "python": {
            "fix": {
              "replace": [
                { "name": "my fix", "command": "echo MY FIX RAN" }
              ]
            }
          }
        }
      }
      """
    And a file "main.py" with content
      """
      # some Python code
      """
    When executing "trident fix --show=verbose"
    Then it prints to STDERR
      """
      1 JSON, 1 Python
      running 3 tasks
      """
    And it prints the lines matching
      """
      fix all \(delete empty folders\)
      delete-empty-folders(\.exe)?$
      fix Python \(my fix\)
      sh(\.exe)? -c 'echo MY FIX RAN'$
      MY FIX RAN
      """
    And it prints the lines matching
      """
      fix JSON \(Biome\)
      biome(\.exe)? format --write trident.json$
      """
    And it does not print any of these lines
      """
      fix Python (Ruff)
      """
    And the exit code is 0
    And it runs the Git commands
      """
      git rev-parse --is-inside-work-tree
      """

  Scenario: disable a stack's fixes
    Given a file "trident.json" with unix newlines
      """
      {
        "stacks": {
          "python": {
            "fix": {
              "replace": []
            }
          }
        }
      }
      """
    And a file "main.py" with content
      """
      # some Python code
      """
    When executing "trident fix --show=verbose"
    Then it prints to STDERR
      """
      1 JSON
      running 2 tasks
      """
    And it prints the lines matching
      """
      fix all \(delete empty folders\)
      delete-empty-folders(\.exe)?$
      fix JSON \(Biome\)
      biome(\.exe)? format --write trident.json$
      """
    And it does not print any of these lines
      """
      fix Python (Ruff)
      """
    And the exit code is 0
    And it runs the Git commands
      """
      git rev-parse --is-inside-work-tree
      """

  Scenario: runs only when files of that stack exist
    Given a file "trident.json" with unix newlines
      """
      {
        "stacks": {
          "python": {
            "fix": {
              "before": [
                { "name": "my fix", "command": "echo MY FIX RAN" }
              ]
            }
          }
        }
      }
      """
    When executing "trident fix --show=verbose"
    Then it prints to STDERR
      """
      1 JSON
      running 2 tasks
      """
    And it prints the lines matching
      """
      fix all \(delete empty folders\)
      delete-empty-folders(\.exe)?$
      fix JSON \(Biome\)
      biome(\.exe)? format --write trident.json$
      """
    And it does not print any of these lines
      """
      my fix
      MY FIX RAN
      """
    And the exit code is 0
    And it runs the Git commands
      """
      git rev-parse --is-inside-work-tree
      """
