@online
Feature: lint Python with Pyright

  Background:
    Given a file "run-that-app" with content
      """
      biome 2.4.0
      delete-empty-folders 0.0.2
      pyright 1.1.414
      ruff 0.15.16
      """
    And a file "trident.json" with unix newlines
      """
      {
        "applications": {
          "git_diff_check": {
            "enabled": false
          },
          "rumdl": {
            "enabled": false
          },
          "taplo": {
            "enabled": false
          }
        }
      }
      """
    And a file "pyrightconfig.json" with unix newlines
      """
      {
        "typeCheckingMode": "strict"
      }
      """

  Scenario: valid Python with Pyright
    Given a file "main.py" with content
      """
      print("Hello, world!")
      """
    And a file "other.py" with content
      """
      print("Hello, other!")
      """
    When executing "trident lint --show=verbose"
    Then it prints the lines matching
      """
      lint Python \(Ruff\)
      ruff(\.exe)? check main.py other.py$
      All checks passed!
      """
    And it prints the lines matching
      """
      type-check Python \(Pyright\)
      pyright(\.exe)? main.py other.py$
      0 errors, 0 warnings, 0 informations
      """
    And it prints the lines matching
      """
      lint JSON \(Biome\)
      biome(\.exe)? lint pyrightconfig.json trident.json$
      """
    And the exit code is 0
    And file "main.py" is unchanged
    And file "other.py" is unchanged
    And it runs the Git commands
      """
      git rev-parse --is-inside-work-tree
      """

  Scenario: unformatted Python
    Given a file "main.py" with content
      """
      print   ("Hello, world!")
      """
    And a file "other.py" with content
      """
      print   ("Hello, other!")
      """
    When executing "trident lint --show=verbose"
    Then it prints the lines matching
      """
      lint Python \(Ruff\)
      ruff(\.exe)? check main.py other.py$
      All checks passed!
      """
    And it prints the lines matching
      """
      type-check Python \(Pyright\)
      pyright(\.exe)? main.py other.py$
      0 errors, 0 warnings, 0 informations
      """
    And it prints the lines matching
      """
      lint JSON \(Biome\)
      biome(\.exe)? lint pyrightconfig.json trident.json$
      """
    And the exit code is 0
    And file "main.py" is unchanged
    And file "other.py" is unchanged
    And it runs the Git commands
      """
      git rev-parse --is-inside-work-tree
      """

  Scenario: typecheck errors
    Given a file "main.py" with content
      """
      a: int = "text"
      print(a)
      """
    And a file "other.py" with content
      """
      b: int = "text"
      print(b)
      """
    When executing "trident lint --show=verbose"
    Then it prints the lines matching
      """
      type-check Python \(Pyright\)
      pyright(\.exe)? main.py other.py$
      2 errors, 0 warnings, 0 informations
      """
    And it prints the lines matching
      """
      lint Python \(Ruff\)
      ruff(\.exe)? check main.py other.py$
      """
    And it prints the lines matching
      """
      lint JSON \(Biome\)
      biome(\.exe)? lint pyrightconfig.json trident.json$
      """
    And the exit code is 1
    And file "main.py" is unchanged
    And file "other.py" is unchanged
    And it runs the Git commands
      """
      git rev-parse --is-inside-work-tree
      """

  Scenario: invalid Python
    Given a file "main.py" with content
      """
      print(123
      """
    And a file "other.py" with content
      """
      print("
      """
    When executing "trident lint --show=verbose"
    Then it prints the lines matching
      """
      lint Python \(Ruff\)
      ruff(\.exe)? check main.py other.py$
      invalid-syntax: unexpected EOF while parsing
      """
    And it prints the lines matching
      """
      type-check Python \(Pyright\)
      pyright(\.exe)? main.py other.py$
      5 errors, 0 warnings, 0 informations
      """
    And it prints the lines matching
      """
      lint JSON \(Biome\)
      biome(\.exe)? lint pyrightconfig.json trident.json$
      """
    And the exit code is 1
    And file "main.py" is unchanged
    And file "other.py" is unchanged
    And it runs the Git commands
      """
      git rev-parse --is-inside-work-tree
      """
