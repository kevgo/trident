Feature: fix TypeScript

  Background:
    Given a file "run-that-app" with content
      """
      biome 2.4.0
      delete-empty-folders 0.0.2
      """

  Scenario: valid TypeScript
    Given a file "main.ts" with unix newlines
      """
      console.log("hello");
      """
    When executing "trident fix --show=verbose"
    Then it prints to STDERR
      """
      1 TypeScript
      running 2 tasks
      """
    And it prints the block
      """
      TypeScript (Biome)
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

  Scenario: unformatted TypeScript
    Given a file "main.ts" with unix newlines
      """
      console.log(  "hello"  );
      """
    And a file "other.ts" with unix newlines
      """
      console.log(  "other"  );
      """
    When executing "trident fix --show=verbose"
    Then it prints to STDERR
      """
      2 TypeScript
      running 2 tasks
      """
    And it prints the lines matching
      """
      fix all \(delete empty folders\)
      delete-empty-folders(\.exe)?$
      fix TypeScript \(Biome\)
      biome(\.exe)? format --write main.ts other.ts$
      """
    And the exit code is 0
    And file "main.ts" now has content
      """
      console.log("hello");
      """
    And file "other.ts" now has content
      """
      console.log("other");
      """
    And it runs the Git commands
      """
      git rev-parse --is-inside-work-tree
      """

  Scenario: invalid TypeScript
    Given a file "main.ts" with unix newlines
      """
      console.log("
      """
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
      Found 2 errors.
      """
    And the exit code is 1
    And file "main.ts" is unchanged
    And it runs the Git commands
      """
      git rev-parse --is-inside-work-tree
      """
