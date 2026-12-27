Feature: unsafe-fix Python

  Background:
    Given a file "run-that-app" with content
      """
      delete-empty-folders 0.0.2
      ruff 0.15.16
      taplo 0.10.0
      """
    And a file "main.py" with content
      """
      def add_to_list(item, items=[]):
          items.append(item)
          return items


      print(add_to_list("a"))  # ["a"]
      print(add_to_list("b"))  # ["a", "b"]
      """
    And a file "ruff.toml" with unix newlines
      """
      [lint]
      extend-select = ["B006"]
      """

  Scenario: fix-unsafe
    When executing "trident fix-unsafe --show=verbose"
    Then it prints to STDERR
      """
      1 Python, 1 TOML
      running 2 tasks
      """
    And it prints the lines matching
      """
      unsafe-fix Python \(Ruff\)
      ruff(\.exe)? check --fix --unsafe-fixes main.py$
      format Python \(Ruff\)
      ruff(\.exe)? format main.py$
      """
    And it prints the lines matching
      """
      unsafe-fix TOML \(Taplo\)
      taplo(\.exe)? format --force ruff.toml$
      """
    And it prints the lines matching
      """
      unsafe-fix TOML \(Taplo\)
      taplo(\.exe)? format --force ruff.toml$
      """
    And the exit code is 0
    And file "main.py" now has content
      """
      def add_to_list(item, items=None):
          if items is None:
              items = []
          items.append(item)
          return items


      print(add_to_list("a"))  # ["a"]
      print(add_to_list("b"))  # ["a", "b"]
      """
    And it runs the Git commands
      """
      git rev-parse --is-inside-work-tree
      """

  Scenario: fix
    When executing "trident fix --show=verbose"
    Then it prints to STDERR
      """
      1 Python, 1 TOML
      running 4 tasks
      """
    And it prints the lines matching
      """
      fix all \(delete empty folders\)
      delete-empty-folders(\.exe)?$
      fix Python \(Ruff\)
      ruff(\.exe)? check --fix main.py$
      B006 Do not use mutable data structures for argument defaults
      No fixes available \(1 hidden fix can be enabled with the `--unsafe-fixes` option\).
      """
    And it prints the lines matching
      """
      fix TOML \(Taplo\)
      taplo(\.exe)? format ruff.toml$
      """
    And the exit code is 1
    And file "main.py" is unchanged
    And it runs the Git commands
      """
      git rev-parse --is-inside-work-tree
      """
