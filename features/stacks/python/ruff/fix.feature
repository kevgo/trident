Feature: fix Python

  Background:
    Given a file "run-that-app" with content
      """
      delete-empty-folders 0.0.2
      ruff 0.15.16
      """

  Scenario: valid Python
    And a file "main.py" with content
      """
      print("Hello, world!")
      """
    And a file "other.py" with content
      """
      print("Hello, other!")
      """
    When executing "trident fix --show=verbose"
    Then it prints to STDERR
      """
      2 Python
      running 3 tasks
      """
    And it prints the lines matching
      """
      fix all \(delete empty folders\)
      delete-empty-folders(\.exe)?$
      fix Python \(Ruff\)
      ruff(\.exe)? check --fix main.py other.py$
      All checks passed!
      format Python \(Ruff\)
      ruff(\.exe)? format main.py other.py$
      2 files left unchanged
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
    When executing "trident fix --show=verbose"
    Then it prints to STDERR
      """
      2 Python
      running 3 tasks
      """
    And it prints the lines matching
      """
      fix all \(delete empty folders\)
      delete-empty-folders(\.exe)?$
      fix Python \(Ruff\)
      ruff(\.exe)? check --fix main.py other.py$
      All checks passed!
      format Python \(Ruff\)
      ruff(\.exe)? format main.py other.py$
      2 files reformatted
      """
    And the exit code is 0
    And file "main.py" now has content
      """
      print("Hello, world!")
      """
    And file "other.py" now has content
      """
      print("Hello, other!")
      """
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
    When executing "trident fix --show=verbose"
    Then it prints to STDERR
      """
      2 Python
      running 3 tasks
      """
    And it prints the lines matching
      """
      fix all \(delete empty folders\)
      delete-empty-folders(\.exe)?$
      fix Python \(Ruff\)
      ruff(\.exe)? check --fix main.py other.py$
      invalid-syntax: missing closing quote in string literal
       --> main.py:1:7
        \|
      1 \| print\("
        \|       \^
        \|
      ^$
      invalid-syntax: unexpected EOF while parsing
       --> main.py:2:1
        \|
      1 \| print\("
        \|        \^
        \|
      ^$
      invalid-syntax: missing closing quote in string literal
       --> other.py:1:7
        \|
      1 \| print\("
        \|       \^
        \|
      ^$
      invalid-syntax: unexpected EOF while parsing
       --> other.py:2:1
        \|
      1 \| print\("
        \|        \^
        \|
      ^$
      Found 4 errors.
      """
    And the exit code is 1
    And file "main.py" is unchanged
    And file "other.py" is unchanged
    And it runs the Git commands
      """
      git rev-parse --is-inside-work-tree
      """
