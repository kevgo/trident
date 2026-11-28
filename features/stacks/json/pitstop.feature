Feature: pitstop JSON

  Background:
    Given a file "run-that-app" with content
      """
      biome 2.4.0
      delete-empty-folders 0.0.2
      """

  Scenario: unformatted JSON
    Given a file "main.json" with unix newlines
      """
      {"key":"value"}
      """
    When executing "trident pitstop --show=output"
    Then it prints to STDERR
      """
      1 JSON
      running 3 tasks
      """
    And it prints the lines
      """
      fix JSON (Biome)
      lint JSON (Biome)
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

  Scenario: unformatted JSON with lint errors
    Given a file "main.json" with unix newlines
      """
      {
      "key":"value",
      "key":"value"
      }
      """
    When executing "trident pitstop --show=output"
    Then it prints to STDERR
      """
      1 JSON
      running 3 tasks
      """
    And it prints the block
      """
      fix JSON (Biome)
      """
    And the exit code is 1
    And file "main.json" now has content
      """
      {
      \t"key": "value",
      \t"key": "value"
      }
      """
    And it runs the Git commands
      """
      git rev-parse --is-inside-work-tree
      """
