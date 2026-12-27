Feature: disable an application's fix operation

  Background:
    Given a file "run-that-app" with content
      """
      biome 2.4.0
      delete-empty-folders 0.0.2
      rumdl 0.2.14
      taplo 0.10.0
      """
    And a file "trident.json" with unix newlines
      """
      {
        "applications": {
          "taplo": {
            "operations": {
              "fix": {
                "enabled": false
              }
            }
          }
        }
      }
      """
    And a file "other.md" with content
      """
      # a markdown file
      """
    And a file "Cargo.toml" with unix newlines
      """
      [package]
      name =      "demo"

      [lints.clippy]
      pedantic = { level = "warn" }
      """

  Scenario: fix skips the application
    When executing "trident fix --show=verbose"
    Then it prints to STDERR
      """
      1 JSON, 1 Markdown
      running 3 tasks
      """
    And it prints the lines matching
      """
      fix all \(delete empty folders\)
      delete-empty-folders(\.exe)?$
      fix Markdown \(rumdl\)
      rumdl(\.exe)? fmt other.md$
      """
    And it prints the lines matching
      """
      fix JSON \(Biome\)
      biome(\.exe)? format --write trident.json$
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
      1 JSON, 1 Markdown, 1 TOML
      running 3 tasks
      """
    And it prints the lines matching
      """
      lint TOML \(Taplo\)
      taplo(.exe)? lint Cargo.toml
      """
    And it prints the lines matching
      """
      lint Markdown \(rumdl\)
      rumdl(.exe)? check other.md
      """
    And the exit code is 0
    And it runs the Git commands
      """
      git rev-parse --is-inside-work-tree
      """

  Scenario: fix-unsafe still runs the application
    When executing "trident fix-unsafe --show=verbose"
    Then it prints to STDERR
      """
      1 JSON, 1 TOML
      running 2 tasks
      """
    And it prints the lines matching
      """
      unsafe-fix TOML \(Taplo\)
      taplo(.exe)? format --force Cargo.toml
      """
    And the exit code is 0
    And it runs the Git commands
      """
      git rev-parse --is-inside-work-tree
      """
