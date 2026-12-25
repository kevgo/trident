Feature: ignore a CSS file

  Background:
    Given a file "run-that-app" with content
      """
      biome 2.4.0
      delete-empty-folders 0.0.2
      """
    And a file "trident.json" with unix newlines
      """
      {
        "ignore-files": ["bad.css"]
      }
      """

  Scenario: linting
    Given a file "good.css" with unix newlines
      """
      .foo {
        color: green;
      }
      """
    And a file "bad.css" with unix newlines
      """
      .bar {
        col
      }
      """
    When executing "trident lint --show=verbose"
    Then it prints to STDERR
      """
      1 CSS, 1 JSON
      running 2 tasks
      """
    And it prints the lines matching
      """
      lint CSS \(Biome\)
      biome(\.exe)? lint good.css$
      """
    And it prints the lines matching
      """
      lint JSON \(Biome\)
      biome(\.exe)? lint trident.json$
      """
    And the exit code is 0
    And file "bad.css" is unchanged
    And file "good.css" is unchanged
    And it runs the Git commands
      """
      git rev-parse --is-inside-work-tree
      """

  Scenario: fixing
    Given a file "good.css" with unix newlines
      """
      .foo {
        color : red ;
      }
      """
    And a file "bad.css" with unix newlines
      """
      .bar {
        color : green ;
      }
      """
    When executing "trident fix --show=verbose"
    Then it prints to STDERR
      """
      1 CSS, 1 JSON
      running 3 tasks
      """
    And it prints the lines matching
      """
      fix all \(delete empty folders\)
      delete-empty-folders(\.exe)?$
      fix CSS \(Biome\)
      biome(\.exe)? format --write good.css$
      """
    And it prints the lines matching
      """
      fix JSON \(Biome\)
      biome(\.exe)? format --write trident.json$
      """
    And the exit code is 0
    And file "good.css" now has content
      """
      .foo {
      \tcolor: red;
      }
      """
    And file "bad.css" is unchanged
    And it runs the Git commands
      """
      git rev-parse --is-inside-work-tree
      """
