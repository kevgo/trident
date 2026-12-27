Feature: unsafe-fix TOML

  Background:
    Given a file "run-that-app" with content
      """
      delete-empty-folders 0.0.2
      taplo 0.10.0
      """
    And a file "main.toml" with unix newlines
      """
      [package
      name="demo"
      version   = "0.2.0"
      """

  Scenario: fix-unsafe
    When executing "trident fix-unsafe --show=verbose"
    Then it prints to STDERR
      """
      1 TOML
      running 1 tasks
      """
    And it prints the lines matching
      """
      unsafe-fix TOML \(Taplo\)
      taplo(\.exe)? format --force main.toml$
      error: invalid TOML
      """
    And the exit code is 0
    And file "main.toml" now has content
      """
      [package
      name="demo"
      version = "0.2.0"
      """
    And it runs the Git commands
      """
      git rev-parse --is-inside-work-tree
      """

  Scenario: fix
    When executing "trident fix --show=verbose"
    Then it prints to STDERR
      """
      1 TOML
      running 2 tasks
      """
    And it prints the lines matching
      """
      fix all \(delete empty folders\)
      delete-empty-folders(\.exe)?$
      fix TOML \(Taplo\)
      taplo(\.exe)? format main.toml$
      error: invalid TOML
      """
    And the exit code is 1
    And file "main.toml" is unchanged
    And it runs the Git commands
      """
      git rev-parse --is-inside-work-tree
      """
