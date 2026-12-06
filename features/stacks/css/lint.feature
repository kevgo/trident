Feature: lint CSS

  Background:
    Given a file "run-that-app" with content
      """
      biome 2.4.0
      delete-empty-folders 0.0.2
      """

  Scenario: valid CSS
    Given a file "main.css" with unix newlines
      """
      .foo {
      \tcolor: red;
      }
      """
    When executing "trident lint --show=verbose"
    Then it prints to STDERR
      """
      1 CSS
      running 1 tasks
      """
    And it prints the lines matching
      """
      lint CSS \(Biome\)
      biome(\.exe)? lint main.css$
      """
    And the exit code is 0
    And file "main.css" is unchanged
    And it runs the Git commands
      """
      git rev-parse --is-inside-work-tree
      """

  Scenario: unformatted CSS
    Given a file "main.css" with unix newlines
      """
      .foo {
        color : red ;
      }
      """
    When executing "trident lint --show=verbose"
    Then it prints to STDERR
      """
      1 CSS
      running 1 tasks
      """
    And it prints the lines matching
      """
      lint CSS \(Biome\)
      biome(\.exe)? lint main.css$
      """
    And the exit code is 0
    And file "main.css" is unchanged
    And it runs the Git commands
      """
      git rev-parse --is-inside-work-tree
      """

  Scenario: invalid CSS
    Given a file "main.css" with unix newlines
      """
      .foo {
        col
      }
      """
    When executing "trident lint --show=verbose"
    Then it prints to STDERR
      """
      1 CSS
      running 1 tasks
      """
    And it prints the lines matching
      """
      lint CSS \(Biome\)
      biome(\.exe)? lint main.css$
      Found 2 errors.
      """
    And the exit code is 1
    And file "main.css" is unchanged
    And it runs the Git commands
      """
      git rev-parse --is-inside-work-tree
      """
