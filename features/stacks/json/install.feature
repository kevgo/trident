@online
Feature: install all JSON tools

  Scenario: not installed
    Given a file "run-that-app" with content
      """
      delete-empty-folders 0.0.2
      """
    And a file "main.json" with unix newlines
      """
      {"key":"value"}
      """
    When executing "trident fix --show=verbose"
    Then it prints the lines matching
      """
      fix all \(delete empty folders\)
      delete-empty-folders(\.exe)?$
      fix JSON \(Biome\)
      biome(\.exe)? format --write main.json$
      """
    And the exit code is 0
    And file "main.json" now has content
      """
      { "key": "value" }
      """
    And file "run-that-app" now has an additional line matching
      """
      biome \d+\.\d+\.\d+
      """
    And it runs the Git commands
      """
      git rev-parse --is-inside-work-tree
      """
