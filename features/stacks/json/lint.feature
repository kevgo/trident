Feature: lint JSON

  Background:
    Given a file "run-that-app" with content
      """
      biome 2.4.0
      delete-empty-folders 0.0.2
      """

  Scenario: valid JSON
    Given a file "main.json" with unix newlines
      """
      { "key": "value" }
      """
    When executing "trident lint --show=verbose"
    Then it prints to STDERR
      """
      1 JSON
      running 1 tasks
      """
    And it prints the lines matching
      """
      lint JSON \(Biome\)
      biome(\.exe)? lint main.json$
      """
    And the exit code is 0
    And file "main.json" is unchanged
    And it runs the Git commands
      """
      git rev-parse --is-inside-work-tree
      """

  Scenario: unformatted JSON
    Given a file "main.json" with unix newlines
      """
      {"key":"value"}
      """
    When executing "trident lint --show=verbose"
    Then it prints to STDERR
      """
      1 JSON
      running 1 tasks
      """
    And it prints the lines matching
      """
      lint JSON \(Biome\)
      biome(\.exe)? lint main.json$
      """
    And the exit code is 0
    And file "main.json" is unchanged
    And it runs the Git commands
      """
      git rev-parse --is-inside-work-tree
      """

  Scenario: invalid JSON
    Given a file "main.json" with unix newlines
      """
      { "key":
      """
    When executing "trident lint --show=verbose"
    Then it prints to STDERR
      """
      1 JSON
      running 1 tasks
      """
    And it prints the lines matching
      """
      Expected an array, an object, or a literal but instead found the end of the file.
      """
    And it prints the lines matching
      """
      lint JSON \(Biome\)
      biome(\.exe)? lint main.json$
      """
    And the exit code is 1
    And file "main.json" is unchanged
    And it runs the Git commands
      """
      git rev-parse --is-inside-work-tree
      """
