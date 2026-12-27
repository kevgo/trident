Feature: precommit JSONC

  Background:
    Given a Git repository
    And a file "run-that-app" with content
      """
      biome 2.4.0
      delete-empty-folders 0.0.2
      """
    And a file "trident.json" with unix newlines
      """
      {
        "applications": {
          "biome": { "ignore-files": ["trident.json"] }
        }
      }
      """

  Scenario: formatted JSONC
    Given a file "main.jsonc" with unix newlines
      """
      { "key": "value" } // comment
      """
    And I ran "git add main.jsonc"
    When executing "trident precommit --show=verbose"
    Then it prints to STDERR
      """
      1 JSONC
      running 2 tasks
      """
    And it prints the lines matching
      """
      fix all \(delete empty folders\)
      delete-empty-folders(\.exe)?$
      fix JSONC \(Biome\)
      biome(\.exe)? format --write main.jsonc$
      """
    And the exit code is 0
    And file "main.jsonc" is unchanged
    And it runs the Git commands
      """
      git rev-parse --is-inside-work-tree
      git status --porcelain=v1 -z --no-renames
      """

  Scenario: unformatted JSONC
    Given a file "main.jsonc" with unix newlines
      """
      {  "key"  :  "value"  } // comment
      """
    And a file "other.jsonc" with unix newlines
      """
      {  "key"  :  "other"  } // comment
      """
    And I ran "git add main.jsonc other.jsonc"
    When executing "trident precommit --show=verbose"
    Then it prints to STDERR
      """
      2 JSONC
      running 2 tasks
      """
    And it prints the lines matching
      """
      fix all \(delete empty folders\)
      delete-empty-folders(\.exe)?$
      fix JSONC \(Biome\)
      biome(\.exe)? format --write main.jsonc other.jsonc$
      """
    And the exit code is 0
    And file "main.jsonc" now has content
      """
      { "key": "value" } // comment
      """
    And file "other.jsonc" now has content
      """
      { "key": "other" } // comment
      """
    And it runs the Git commands
      """
      git rev-parse --is-inside-work-tree
      git status --porcelain=v1 -z --no-renames
      git add -- main.jsonc other.jsonc
      """

  Scenario: invalid JSONC
    Given a file "main.jsonc" with unix newlines
      """
      { "key":
      """
    And I ran "git add main.jsonc"
    When executing "trident precommit --show=verbose"
    Then it prints to STDERR
      """
      1 JSONC
      running 2 tasks
      """
    And it prints the lines matching
      """
      fix all \(delete empty folders\)
      delete-empty-folders(\.exe)?$
      fix JSONC \(Biome\)
      biome(\.exe)? format --write main.jsonc$
      Expected an array, an object, or a literal but instead found the end of the file.
      """
    And the exit code is 0
    And file "main.jsonc" is unchanged
    And it runs the Git commands
      """
      git rev-parse --is-inside-work-tree
      git status --porcelain=v1 -z --no-renames
      """
