Feature: lint Python

  Background:
    Given a file "run-that-app" with content
      """
      delete-empty-folders 0.0.2
      ruff 0.15.16
      """

  Scenario: valid Python
    Given a file "main.py" with content
      """
      print("Hello, world!")
      """
    And a file "other.py" with content
      """
      print("Hello, other!")
      """
    When executing "trident lint --show=verbose"
    Then it prints to STDERR
      """
      2 Python
      running 1 tasks
      """
    And it prints the lines matching
      """
      lint Python \(Ruff\)
      ruff(\.exe)? check main.py other.py$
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
    Then it prints to STDERR
      """
      2 Python
      running 1 tasks
      """
    And it prints the lines matching
      """
      lint Python \(Ruff\)
      ruff(\.exe)? check main.py other.py$
      """
    And the exit code is 0
    And file "main.py" is unchanged
    And file "other.py" is unchanged
    And it runs the Git commands
      """
      git rev-parse --is-inside-work-tree
      """

  Scenario: invalid Python
    Given a file "main.py" with content
      """
      print("
      """
    And a file "other.py" with content
      """
      print("
      """
    When executing "trident lint --show=verbose"
    Then it prints to STDERR
      """
      2 Python
      running 1 tasks
      """
    And it prints the lines matching
      """
      lint Python \(Ruff\)
      ruff(\.exe)? check main.py other.py$
       --> main.py:1:7
       --> other.py:1:7
      """
    And the exit code is 1
    And file "main.py" is unchanged
    And file "other.py" is unchanged
    And it runs the Git commands
      """
      git rev-parse --is-inside-work-tree
      """
