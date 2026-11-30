Feature: stack-specific lints

  Background:
    Given a file "run-that-app" with content
      """
      biome 2.4.0
      delete-empty-folders 0.0.2
      ruff 0.15.16
      """

  Scenario: "additional-lints" adds custom lints to the built-in ones for that stack
    Given a file "trident.json" with unix newlines
      """
      {
        "stacks": {
          "python": {
            "lint": {
              "add": [
                { "name": "my lint", "command": "echo MY LINT RAN" }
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
    When executing "trident lint --show=output"
    Then it prints to STDERR
      """
      1 JSON, 1 Python
      running 3 tasks
      """
    And it prints the block
      """
      lint Python (Ruff)
      """
    And it prints the block
      """
      lint Python (my lint)
      MY LINT RAN
      """
    And the exit code is 0
    And it runs the Git commands
      """
      git rev-parse --is-inside-work-tree
      """

  Scenario: "replace-lints" replaces the built-in lints for that stack
    Given a file "trident.json" with unix newlines
      """
      {
        "stacks": {
          "python": {
            "lint": {
              "replace": [
                { "name": "my lint", "command": "echo MY LINT RAN" }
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
    When executing "trident lint --show=output"
    Then it prints to STDERR
      """
      1 JSON, 1 Python
      running 2 tasks
      """
    And it prints the block
      """
      lint Python (my lint)
      MY LINT RAN
      """
    And it does not print any of these lines
      """
      lint Python (Ruff)
      """
    And the exit code is 0
    And it runs the Git commands
      """
      git rev-parse --is-inside-work-tree
      """

  Scenario: disable a stack's lints
    Given a file "trident.json" with unix newlines
      """
      {
        "stacks": {
          "python": {
            "lint": {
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
    When executing "trident lint --show=output"
    Then it prints to STDERR
      """
      1 JSON
      running 1 tasks
      """
    And it prints the block
      """
      lint JSON (Biome)
      """
    And it does not print any of these lines
      """
      lint Python (Ruff)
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
            "lint": {
              "add": [
                { "name": "my lint", "command": "echo MY LINT RAN" }
              ]
            }
          }
        }
      }
      """
    When executing "trident lint --show=output"
    Then it prints to STDERR
      """
      1 JSON
      running 1 tasks
      """
    And it prints the block
      """
      lint JSON (Biome)
      """
    And it does not print any of these lines
      """
      my lint
      MY LINT RAN
      """
    And the exit code is 0
    And it runs the Git commands
      """
      git rev-parse --is-inside-work-tree
      """
