Feature: disable an application's fix-unsafe operation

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
              "fix-unsafe": {
                "enabled": false
              }
            }
          }
        }
      }
      """
    And a file "other.css" with unix newlines
      """
      .foo {
      \tcolor: red;
      }
      """
    And a file "Cargo.toml" with unix newlines
      """
      [package]
      name =      "demo"

      [lints.clippy]
      pedantic = { level = "warn", priority = -1 }
      """

  Scenario: fix-unsafe skips the application
    When executing "trident fix-unsafe --show=verbose"
    Then it prints to STDERR
      """
      1 CSS, 1 JSON
      running 2 tasks
      """
    And it prints the lines matching
      """
      unsafe-fix CSS \(Biome\)
      biome(\.exe)? lint --write --unsafe other.css$
      """
    And it prints the lines matching
      """
      unsafe-fix JSON \(Biome\)
      biome(\.exe)? lint --write --unsafe trident.json$
      """
    And it does not print
      """
      Taplo
      """
    And the exit code is 0
    And file "Cargo.toml" is unchanged
    And it runs the Git commands
      """
      git rev-parse --is-inside-work-tree
      """

  Scenario: lint still runs the application
    When executing "trident lint --show=verbose"
    Then it prints to STDERR
      """
      1 CSS, 1 JSON, 1 TOML
      running 3 tasks
      """
    And it prints the lines matching
      """
      lint TOML \(Taplo\)
      taplo(.exe)? lint Cargo.toml
      """
    And it prints the lines matching
      """
      lint CSS \(Biome\)
      biome(.exe)? lint other.css
      """
    And the exit code is 0
    And it runs the Git commands
      """
      git rev-parse --is-inside-work-tree
      """

  Scenario: fix still runs the application
    When executing "trident fix --show=verbose"
    Then it prints to STDERR
      """
      1 CSS, 1 JSON, 1 TOML
      running 4 tasks
      """
    And it prints the lines matching
      """
      fix TOML \(Taplo\)
      taplo(.exe)? format Cargo.toml
      """
    And it prints the lines matching
      """
      fix CSS \(Biome\)
      biome(.exe)? format --write other.css
      """
    And the exit code is 0
    And it runs the Git commands
      """
      git rev-parse --is-inside-work-tree
      """
