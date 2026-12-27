Feature: lint a Tikibase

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
    When executing "trident lint --show=verbose"
    Then it prints to STDERR
      """
      1 JSON, 2 Markdown
      running 3 tasks
      """
    And it prints the lines matching
      """
      lint Markdown \(tikibase\)
      tikibase(\.exe)? check$
      """
    And it prints the lines matching
      """
      lint Markdown \(rumdl\)
      rumdl(\.exe)? check one.md two.md$
      """
    And it prints the lines matching
      """
      lint JSON \(Biome\)
      biome(\.exe)? lint tikibase.json$
      """
    And the exit code is 0
    And all files are unchanged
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
    When executing "trident lint --show=verbose"
    Then it prints to STDERR
      """
      1 JSON, 2 Markdown
      running 3 tasks
      """
    And it prints the lines matching
      """
      lint Markdown \(tikibase\)
      tikibase(\.exe)? check$
      two.md:1  document is not connected to any other documents
      two.md:1  missing link to one.md
      """
    And it prints the lines matching
      """
      lint Markdown \(rumdl\)
      rumdl(\.exe)? check one.md two.md$
      """
    And it prints the lines matching
      """
      lint JSON \(Biome\)
      biome(\.exe)? lint tikibase.json$
      """
    And the exit code is 2
    And all files are unchanged
    And it runs the Git commands
      """
      git rev-parse --is-inside-work-tree
      """

  Scenario: invalid Markdown
    Given a file "main.md" with content
      """
      text
      """
    When executing "trident lint --show=verbose"
    Then it prints to STDERR
      """
      1 JSON, 1 Markdown
      running 3 tasks
      """
    And it prints the lines matching
      """
      lint Markdown \(tikibase\)
      tikibase(\.exe)? check$
      main.md:1  no title section
      """
    And it prints the lines matching
      """
      lint Markdown \(rumdl\)
      rumdl(\.exe)? check main.md$
      main.md:1:1: \[MD041\] First line in file should be a level 1 heading
      """
    And it prints the lines matching
      """
      lint JSON \(Biome\)
      biome(\.exe)? lint tikibase.json$
      """
    And the exit code is 1
    And all files are unchanged
    And it runs the Git commands
      """
      git rev-parse --is-inside-work-tree
      """
