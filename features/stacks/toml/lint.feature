Feature: lint TOML

  Background:
    Given a file "run-that-app" with content
      """
      delete-empty-folders 0.0.2
      taplo 0.10.0
      """

  Scenario: valid TOML
    Given a file "main.toml" with unix newlines
      """
      key = "value"
      """
    When executing "trident lint --show=verbose"
    Then it prints to STDERR
      """
      1 TOML
      running 1 tasks
      """
    And it prints the lines matching
      """
      lint TOML \(Taplo\)
      taplo(\.exe)? lint main.toml$
      """
    And the exit code is 0
    And file "main.toml" is unchanged
    And it runs the Git commands
      """
      git rev-parse --is-inside-work-tree
      """

  Scenario: unformatted TOML
    Given a file "main.toml" with unix newlines
      """
      key =     "value"
      """
    When executing "trident lint --show=verbose"
    Then it prints to STDERR
      """
      1 TOML
      running 1 tasks
      """
    And it prints the lines matching
      """
      lint TOML \(Taplo\)
      taplo(\.exe)? lint main.toml$
      """
    And the exit code is 0
    And file "main.toml" is unchanged
    And it runs the Git commands
      """
      git rev-parse --is-inside-work-tree
      """

  Scenario: invalid TOML
    Given a file "main.toml" with unix newlines
      """
      key = "
      """
    And a file "other.toml" with unix newlines
      """
      other = "
      """
    When executing "trident lint --show=verbose"
    Then it prints to STDERR
      """
      2 TOML
      running 1 tasks
      """
    And it prints the lines matching
      """
      lint TOML \(Taplo\)
      taplo(\.exe)? lint main.toml other.toml$
      error: invalid TOML
      """
    And the exit code is 1
    And file "main.toml" is unchanged
    And it runs the Git commands
      """
      git rev-parse --is-inside-work-tree
      """
