@online
Feature: install all TypeScript tools

  Scenario: not installed
    Given a file "main.ts" with unix newlines
      """
      console.log(  "hello"  );
      """
    When executing "trident fix --show=verbose"
    Then it prints the lines to STDERR
      """
      Talking to GitHub API (https://api.github.com/repos/biomejs/biome/releases/latest) ... ok
      """
    And it prints the lines matching
      """
      fix all \(delete empty folders\)
      delete-empty-folders(\.exe)?$
      fix TypeScript \(Biome\)
      biome(\.exe)? format --write main.ts$
      """
    And the exit code is 0
    And file "main.ts" now has content
      """
      console.log("hello");
      """
    And file "run-that-app" now has an additional line matching
      """
      delete-empty-folders \d+\.\d+\.\d+
      biome \d+\.\d+\.\d+
      """
    And it runs the Git commands
      """
      git rev-parse --is-inside-work-tree
      """
