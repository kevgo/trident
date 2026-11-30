Feature: ignore files for an application

  Background:
    Given a file "run-that-app" with content
      """
      biome 2.4.0
      delete-empty-folders 0.0.2
      taplo 0.10.0
      """
    And a file "Cargo.toml" with unix newlines
      """
      [package]
      name = "demo"
      """
    And a file "config.toml" with unix newlines
      """
      key = "value"
      """

  Scenario: lint honors application-level ignored files
    Given a file "trident.json" with unix newlines
      """
      {
        "applications": {
          "taplo": {
            "ignore-files": ["Cargo.toml"]
          }
        }
      }
      """
    When executing "trident lint --show=verbose"
    Then it prints to STDERR
      """
      1 JSON, 2 TOML
      running 2 tasks
      """
    And it prints the lines matching
      """
      lint TOML \(Taplo\)
      taplo(\.exe)? lint config.toml
      """
    And it does not print
      """
      Cargo.toml
      """
    And the exit code is 0
    And it runs the Git commands
      """
      git rev-parse --is-inside-work-tree
      """

  Scenario: fix honors application-level ignored files
    Given a file "trident.json" with unix newlines
      """
      {
        "applications": {
          "taplo": {
            "ignore-files": ["Cargo.toml"]
          }
        }
      }
      """
    And a file "config.toml" with unix newlines
      """
      key =     "value"
      """
    When executing "trident fix --show=verbose"
    Then it prints to STDERR
      """
      1 JSON, 2 TOML
      running 3 tasks
      """
    And it prints the lines matching
      """
      fix TOML \(Taplo\)
      taplo(.exe)? format config.toml
      """
    And it does not print
      """
      Cargo.toml
      """
    And the exit code is 0
    And file "config.toml" now has content
      """
      key = "value"
      """
    And file "Cargo.toml" is unchanged
    And it runs the Git commands
      """
      git rev-parse --is-inside-work-tree
      """

  Scenario: lint honors globally ignored files
    Given a file "trident.json" with unix newlines
      """
      {
        "ignore-files": ["Cargo.toml"]
      }
      """
    When executing "trident lint --show=verbose"
    Then it prints to STDERR
      """
      1 JSON, 1 TOML
      running 2 tasks
      """
    And it prints the lines matching
      """
      lint TOML \(Taplo\)
      taplo(.exe)? lint config.toml
      """
    And it does not print
      """
      Cargo.toml
      """
    And the exit code is 0
    And it runs the Git commands
      """
      git rev-parse --is-inside-work-tree
      """

  Scenario: fix honors globally ignored files
    Given a file "trident.json" with unix newlines
      """
      {
        "ignore-files": ["Cargo.toml"]
      }
      """
    When executing "trident fix --show=verbose"
    Then it prints to STDERR
      """
      1 JSON, 1 TOML
      running 3 tasks
      """
    And it prints the lines matching
      """
      fix TOML \(Taplo\)
      taplo(.exe)? format config.toml
      """
    And it does not print
      """
      Cargo.toml
      """
    And the exit code is 0
    And it runs the Git commands
      """
      git rev-parse --is-inside-work-tree
      """
