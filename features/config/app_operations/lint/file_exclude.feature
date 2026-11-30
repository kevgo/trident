Feature: exclude a file from being linted by a specific app only

  Background:
    Given a file "run-that-app" with content
      """
      biome 2.4.0
      delete-empty-folders 0.0.2
      taplo 0.10.0
      """
    And a file "trident.json" with unix newlines
      """
      {
        "applications": {
          "taplo": {
            "operations": {
              "lint": {
                "ignore-files": ["Cargo.toml"]
              }
            }
          }
        }
      }
      """
    And a file "other.toml" with unix newlines
      """
      key =     "value"
      """
    And a file "Cargo.toml" with unix newlines
      """
      [package]
      name =      "demo"

      [lints.clippy]
      pedantic = { level = "warn" }
      """

  Scenario: lint ignores the file
    When executing "trident lint --show=verbose"
    Then it prints to STDERR
      """
      1 JSON, 2 TOML
      running 2 tasks
      """
    And it prints the lines matching
      """
      lint TOML \(Taplo\)
      taplo(.exe)? lint other.toml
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

  Scenario: fix still formats the file
    When executing "trident fix --show=verbose"
    Then it prints to STDERR
      """
      1 JSON, 2 TOML
      running 3 tasks
      """
    And it prints the lines matching
      """
      fix TOML \(Taplo\)
      taplo(.exe)? format Cargo.toml other.toml
      """
    And the exit code is 0
    And file "Cargo.toml" now has content
      """
      [package]
      name = "demo"

      [lints.clippy]
      pedantic = { level = "warn" }
      """
    And file "other.toml" now has content
      """
      key = "value"
      """
    And it runs the Git commands
      """
      git rev-parse --is-inside-work-tree
      """

  Scenario: fix-unsafe still formats the file
    When executing "trident fix-unsafe --show=verbose"
    Then it prints to STDERR
      """
      1 JSON, 2 TOML
      running 2 tasks
      """
    And it prints the lines matching
      """
      unsafe-fix TOML \(Taplo\)
      taplo(.exe)? format --force Cargo.toml other.toml
      """
    And the exit code is 0
    And file "Cargo.toml" now has content
      """
      [package]
      name = "demo"

      [lints.clippy]
      pedantic = { level = "warn" }
      """
    And file "other.toml" now has content
      """
      key = "value"
      """
    And it runs the Git commands
      """
      git rev-parse --is-inside-work-tree
      """
