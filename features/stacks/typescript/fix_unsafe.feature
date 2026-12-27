Feature: unsafe-fix TypeScript

  Background:
    Given a file "run-that-app" with content
      """
      biome 2.4.0
      delete-empty-folders 0.0.2
      """
    And a file "main.ts" with unix newlines
      """
      const name = "Alice";
      const greeting = "Hello, " + name + "!";
      """

  Scenario: fix-unsafe
    When executing "trident fix-unsafe --show=verbose"
    Then it prints to STDERR
      """
      1 TypeScript
      running 1 tasks
      """
    And it prints the lines matching
      """
      unsafe-fix TypeScript \(Biome\)
      biome(\.exe)? lint --write --unsafe main.ts$
      """
    And the exit code is 0
    And file "main.ts" now has content
      """
      const name = "Alice";
      const _greeting = `Hello, ${name}!`;
      """
    And it runs the Git commands
      """
      git rev-parse --is-inside-work-tree
      """

  Scenario: fix
    When executing "trident fix --show=verbose"
    Then it prints to STDERR
      """
      1 TypeScript
      running 2 tasks
      """
    And it prints the lines matching
      """
      fix all \(delete empty folders\)
      delete-empty-folders(\.exe)?$
      fix TypeScript \(Biome\)
      biome(\.exe)? format --write main.ts$
      """
    And the exit code is 0
    And file "main.ts" is unchanged
    And it runs the Git commands
      """
      git rev-parse --is-inside-work-tree
      """
