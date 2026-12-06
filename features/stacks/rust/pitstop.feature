Feature: pitstop Rust

  Background:
    Given a file "run-that-app" with content
      """
      biome 2.4.0
      delete-empty-folders 0.0.2
      """
    And a file "main.rs" with content
      """
      // some Rust code
      """

  Scenario: no custom tools defined
    When executing "trident pitstop --show=verbose"
    Then it prints to STDERR
      """
      running 1 tasks
      """
    And it prints the lines matching
      """
      fix all \(delete empty folders\)
      delete-empty-folders(\.exe)?$
      """
    And the exit code is 0
    And file "main.rs" is unchanged
    And it runs the Git commands
      """
      git rev-parse --is-inside-work-tree
      """

  Scenario: custom linters and fixes defined
    Given a file "trident.json" with unix newlines
      """
      {
        "stacks": {
          "rust": {
            "fix": {
              "replace": [
                {
                  "command": "echo 'custom fix running'",
                  "name": "my custom fix"
                }
              ]
            },
            "lint": {
              "replace": [
                {
                  "command": "echo 'custom linter running'",
                  "name": "my custom linter"
                }
              ]
            }
          }
        }
      }
      """
    When executing "trident pitstop --show=verbose"
    Then it prints to STDERR
      """
      1 JSON, 1 Rust
      running 5 tasks
      """
    And it prints the lines matching
      """
      fix all \(delete empty folders\)
      delete-empty-folders(\.exe)?$
      fix Rust \(my custom fix\)
      sh(\.exe)? -c "echo 'custom fix running'"$
      custom fix running
      """
    And it prints the lines matching
      """
      lint Rust \(my custom linter\)
      sh(\.exe)? -c "echo 'custom linter running'"$
      custom linter running
      """
    And it prints the lines matching
      """
      fix JSON \(Biome\)
      biome(\.exe)? format --write trident.json$
      lint JSON \(Biome\)
      biome(\.exe)? lint trident.json$
      """
    And the exit code is 0
    And file "main.rs" is unchanged
    And it runs the Git commands
      """
      git rev-parse --is-inside-work-tree
      """
