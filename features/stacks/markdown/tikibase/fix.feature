Feature: fix Markdown with Tikibase

  Background:
    Given a file "run-that-app" with content
      """
      biome 2.4.0
      delete-empty-folders 0.0.2
      rumdl 0.2.14
      tikibase 0.6.2
      """
    And a file "tikibase.json" with unix newlines
      """
      {
        "ignore": [
          "run-that-app"
        ],
        "bidiLinks": true
      }
      """

  Scenario: valid Markdown
    Given a file "one.md" with content
      """
      # One

      also check out [Two](two.md)
      """
    And a file "two.md" with content
      """
      # Two

      also check out [One](one.md)
      """
    When executing "trident fix --show=verbose"
    Then it prints to STDERR
      """
      1 JSON, 2 Markdown
      running 4 tasks
      """
    And it prints the lines matching
      """
      fix all \(delete empty folders\)
      delete-empty-folders(\.exe)?$
      fix Markdown \(tikibase\)
      tikibase(\.exe)? fix$
      fix Markdown \(rumdl\)
      rumdl(\.exe)? fmt one.md two.md$
      """
    And it prints the lines matching
      """
      fix JSON \(Biome\)
      biome(\.exe)? format --write tikibase.json$
      """
    And the exit code is 0
    And file "one.md" is unchanged
    And file "two.md" is unchanged
    And it runs the Git commands
      """
      git rev-parse --is-inside-work-tree
      """

  Scenario: unformatted Markdown
    Given a file "one.md" with content
      """
      # One

      also check out [Two](two.md)
      """
    And a file "two.md" with content
      """
      # Two
      """
    When executing "trident fix --show=verbose"
    Then it prints to STDERR
      """
      1 JSON, 2 Markdown
      running 4 tasks
      """
    And it prints the lines matching
      """
      fix all \(delete empty folders\)
      delete-empty-folders(\.exe)?$
      fix Markdown \(tikibase\)
      tikibase(\.exe)? fix$
      two.md:3  added one.md to occurrences section
      fix Markdown \(rumdl\)
      rumdl(\.exe)? fmt one.md two.md$
      """
    And it prints the lines matching
      """
      fix JSON \(Biome\)
      biome(\.exe)? format --write tikibase.json$
      """
    And the exit code is 0
    And file "two.md" now has content
      """
      # Two

      ## occurrences

      - [One](one.md)
      """
    And file "one.md" is unchanged
    And it runs the Git commands
      """
      git rev-parse --is-inside-work-tree
      """

  Scenario: invalid Markdown
    Given a file "main.md" with content
      """
      # hello

      [e]()
      """
    When executing "trident fix --show=verbose"
    Then it prints to STDERR
      """
      1 JSON, 1 Markdown
      running 4 tasks
      """
    And it prints the lines matching
      """
      fix all \(delete empty folders\)
      delete-empty-folders(\.exe)?$
      fix Markdown \(tikibase\)
      tikibase(\.exe)? fix$
      """
    And it prints the lines matching
      """
      fix Markdown \(rumdl\)
      rumdl(\.exe)? fmt main.md$
      main.md:3:1: \[MD042\] Empty link found: \[e\]\(\)
      """
    And it prints the lines matching
      """
      fix JSON \(Biome\)
      biome(\.exe)? format --write tikibase.json$
      """
    And the exit code is 0
    And file "main.md" is unchanged
    And it runs the Git commands
      """
      git rev-parse --is-inside-work-tree
      """
