Feature: keep-sorted support

  Background:
    Given a file "run-that-app" with content
      """
      biome 2.4.0
      delete-empty-folders 0.0.2
      keep-sorted 0.9.1
      ripgrep 15.2.0
      taplo 0.10.0
      """
    And a file "unsorted_1.toml" with unix newlines
      """
      # keep-sorted start
      a = 1
      b = 1
      # keep-sorted end
      """
    And a file "unsorted_2.toml" with unix newlines
      """
      # keep-sorted start
      c = 1
      d = 1
      # keep-sorted end
      """

  Scenario: keep-sorted is disabled by default
    When executing "trident fix --show=verbose"
    Then it prints to STDERR
      """
      2 TOML
      running 2 tasks
      """
    And it prints the lines matching
      """
      fix all \(delete empty folders\)
      delete-empty-folders(\.exe)?$
      fix TOML \(Taplo\)
      taplo(\.exe)? format unsorted_1.toml unsorted_2.toml$
      """
    And it does not print
      """
      keep-sorted
      """
    And file "unsorted_1.toml" is unchanged
    And file "unsorted_2.toml" is unchanged
    And it runs the Git commands
      """
      git rev-parse --is-inside-work-tree
      """

  Scenario: keep-sorted sorts marker-bearing files when enabled
    Given a file "trident.json" with unix newlines
      """
      {
        "applications": {
          "keep-sorted": {
            "enabled": true
          }
        }
      }
      """
    When executing "trident fix --show=verbose"
    Then it prints to STDERR
      """
      1 JSON, 2 TOML
      running 4 tasks
      """
    And it prints the lines matching
      """
      fix all \(delete empty folders\)
      delete-empty-folders(\.exe)?$
      fix TOML \(keep-sorted\)
      keep-sorted(\.exe)? unsorted_1.toml unsorted_2.toml$
      fix TOML \(Taplo\)
      taplo(\.exe)? format unsorted_1.toml unsorted_2.toml$
      """
    And it prints the lines matching
      """
      fix JSON \(Biome\)
      biome(\.exe)? format --write trident.json$
      """
    And the exit code is 0
    And file "unsorted_1.toml" now has content
      """
      # keep-sorted start
      a = 1
      b = 1
      # keep-sorted end
      """
    And file "unsorted_2.toml" now has content
      """
      # keep-sorted start
      c = 1
      d = 1
      # keep-sorted end
      """
    And it runs the Git commands
      """
      git rev-parse --is-inside-work-tree
      """

  Scenario: does not sort globally ignored files
    Given a file "trident.json" with unix newlines
      """
      {
        "ignore-files": ["unsorted_1.toml"],
        "applications": {
          "keep-sorted": {
            "enabled": true
          }
        }
      }
      """
    When executing "trident fix --show=verbose"
    Then it prints to STDERR
      """
      1 JSON, 1 TOML
      running 4 tasks
      """
    And it prints the block
      """
      keep-sorted
      """
    And it prints the lines matching
      """
      fix all \(delete empty folders\)
      delete-empty-folders(\.exe)?$
      fix TOML \(keep-sorted\)
      keep-sorted(\.exe)? unsorted_2.toml$
      fix TOML \(Taplo\)
      taplo(\.exe)? format unsorted_2.toml$
      """
    And it prints the lines matching
      """
      fix JSON \(Biome\)
      biome(\.exe)? format --write trident.json$
      """
    And file "unsorted_2.toml" now has content
      """
      # keep-sorted start
      c = 1
      d = 1
      # keep-sorted end
      """
    And file "unsorted_1.toml" is unchanged
    And it runs the Git commands
      """
      git rev-parse --is-inside-work-tree
      """

  Scenario: does not sort files that should not be sorted
    Given a file "trident.json" with unix newlines
      """
      {
        "applications": {
          "keep-sorted": {
            "enabled": true,
            "ignore-files": ["unsorted_1.toml"]
          }
        }
      }
      """
    When executing "trident fix --show=verbose"
    Then it prints to STDERR
      """
      1 JSON, 2 TOML
      running 4 tasks
      """
    And it prints the block
      """
      keep-sorted
      """
    And it prints the lines matching
      """
      fix all \(delete empty folders\)
      delete-empty-folders(\.exe)?$
      fix TOML \(keep-sorted\)
      keep-sorted(\.exe)? unsorted_2.toml$
      fix TOML \(Taplo\)
      taplo(\.exe)? format unsorted_1.toml unsorted_2.toml$
      """
    And it prints the lines matching
      """
      fix JSON \(Biome\)
      biome(\.exe)? format --write trident.json$
      """
    And file "unsorted_2.toml" now has content
      """
      # keep-sorted start
      c = 1
      d = 1
      # keep-sorted end
      """
    And file "unsorted_1.toml" is unchanged
    And it runs the Git commands
      """
      git rev-parse --is-inside-work-tree
      """
