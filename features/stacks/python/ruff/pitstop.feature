Feature: pitstop Python

  Background:
    Given a file "run-that-app" with content
      """
      delete-empty-folders 0.0.2
      ruff 0.15.16
      """

  Scenario: unformatted Python
    Given a file "main.py" with content
      """
      print   ("Hello, world!")
      """
    When executing "trident pitstop --show=verbose"
    Then it prints to STDERR
      """
      1 Python
      running 4 tasks
      """
    And it prints the lines matching
      """
      fix all \(delete empty folders\)
      delete-empty-folders(\.exe)?$
      fix Python \(Ruff\)
      ruff(\.exe)? check --fix main.py$
      All checks passed!
      format Python \(Ruff\)
      ruff(\.exe)? format main.py$
      1 file reformatted
      lint Python \(Ruff\)
      ruff(\.exe)? check main.py$
      All checks passed!
      """
    And the exit code is 0
    And file "main.py" now has content
      """
      print("Hello, world!")
      """
    And it runs the Git commands
      """
      git rev-parse --is-inside-work-tree
      """

  Scenario: unformatted Python with lint errors
    Given a file "main.py" with content
      """
      def greet():
        a   =   1
      """
    When executing "trident pitstop --show=verbose"
    Then it prints to STDERR
      """
      1 Python
      running 4 tasks
      """
    And it prints the lines matching
      """
      fix all \(delete empty folders\)
      delete-empty-folders(\.exe)?$
      fix Python \(Ruff\)
      ruff(\.exe)? check --fix main.py$
      F841 Local variable `a` is assigned to but never used
       --> main.py:2:3
        \|
      1 \| def greet\(\):
      2 \|   a   =   1
        \|   \^
        \|
      help: Remove assignment to unused variable `a`
      ^$
      Found 1 error.
      No fixes available \(1 hidden fix can be enabled with the `--unsafe-fixes` option\).
      """
    And the exit code is 1
    And file "main.py" is unchanged
    And it runs the Git commands
      """
      git rev-parse --is-inside-work-tree
      """
