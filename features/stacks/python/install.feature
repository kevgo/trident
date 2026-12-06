@online
Feature: install all Python tools

  Scenario: not installed
    Given a file "run-that-app" with content
      """
      biome 2.4.0
      """
    And a file "main.py" with content
      """
      print    ("Hello, world!")
      """
    And a file "pyrightconfig.json" with unix newlines
      """
      {
        "typeCheckingMode": "strict"
      }
      """
    When executing "trident lint --show=verbose"
    Then it prints the lines to STDERR
      """
      Talking to GitHub API (https://api.github.com/repos/microsoft/pyright/releases/latest) ... ok
      Talking to GitHub API (https://api.github.com/repos/astral-sh/ruff/releases/latest) ... ok
      """
    And it prints the lines matching
      """
      lint Python \(Ruff\)
      ruff(\.exe)? check main.py$
      All checks passed!
      """
    And it prints the lines matching
      """
      type-check Python \(Pyright\)
      pyright(\.exe)? main.py$
      0 errors, 0 warnings, 0 informations
      """
    And it prints the lines matching
      """
      lint JSON \(Biome\)
      biome(\.exe)? lint pyrightconfig.json$
      """
    And the exit code is 0
    And file "run-that-app" now has an additional line matching
      """
      pyright \d+\.\d+\.\d+
      ruff \d+\.\d+\.\d+
      """
    And file "main.py" is unchanged
    And it runs the Git commands
      """
      git rev-parse --is-inside-work-tree
      """
