Feature: fix JSON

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
    When executing "trident fix --show=verbose"
    Then it prints to STDERR
      """
      1 JSON
      running 2 tasks
      """
    And it prints the lines matching
      """
      fix all \(delete empty folders\)
      delete-empty-folders(\.exe)?$
      fix JSON \(Biome\)
      biome(\.exe)? format --write main.json$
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
    When executing "trident fix --show=verbose"
    Then it prints to STDERR
      """
      1 JSON
      running 2 tasks
      """
    And it prints the lines matching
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
    And it runs the Git commands
      """
      git rev-parse --is-inside-work-tree
      """

  Scenario: invalid JSON
    Given a file "main.json" with unix newlines
      """
      { "key":
      """
    When executing "trident fix --show=verbose"
    Then it prints to STDERR
      """
      1 JSON
      running 2 tasks
      """
    And it prints the lines matching
      """
      fix all \(delete empty folders\)
      delete-empty-folders(\.exe)?$
      fix JSON \(Biome\)
      biome(\.exe)? format --write main.json$
      Expected an array, an object, or a literal but instead found the end of the file
      """
    And the exit code is 1
    And file "main.json" is unchanged
    And it runs the Git commands
      """
      git rev-parse --is-inside-work-tree
      """
