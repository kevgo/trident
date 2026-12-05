Feature: disable a stack

  Background:
    Given a file "run-that-app" with content
      """
      biome 2.4.0
      delete-empty-folders 0.0.2
      rumdl 0.2.14
      tikibase 0.6.2
      """
    And a file "trident.json" with unix newlines
      """
      {
        "stacks": {
          "json": {
            "enabled": false,
            "lint": {
              "add": [
                { "name": "custom JSON lint", "command": "echo CUSTOM JSON LINT RAN" }
              ]
            },
            "fix": {
              "after": [
                { "name": "custom JSON fix", "command": "echo CUSTOM JSON FIX RAN" }
              ]
            },
            "test": [
              { "name": "JSON test", "command": "echo JSON TEST RAN" }
            ]
          },
          "markdown": {
            "test": [
              { "name": "Markdown test", "command": "echo MARKDOWN TEST RAN" }
            ]
          }
        }
      }
      """
    And a file "tikibase.json" with unix newlines
      """
      {
        "ignore": [
          "run-that-app",
          "trident.json",
          "unformatted.json"
        ],
        "bidiLinks": true
      }
      """
    And a file "unformatted.json" with unix newlines
      """
      {"key":"value"}
      """
    And a file "one.md" with content
      """
      # One

      also check out [Two](two.md)
      """
    And a file "two.md" with content
      """
      # Two

      also check out [One](one.md)
      """

  Scenario: lint runs no tools of the disabled stack, but tools of other stacks still see its files
    When executing "trident lint --show=verbose"
    Then it prints to STDERR
      """
      2 Markdown
      running 2 tasks
      """
    And it prints the lines matching
      """
      lint Markdown \(tikibase\)
      tikibase(.exe)? check$
      """
    And it prints the lines matching
      """
      lint Markdown \(rumdl\)
      rumdl(.exe)? check one.md two.md$
      """
    And it does not print
      """
      JSON
      """
    And the exit code is 0
    And all files are unchanged
    And it runs the Git commands
      """
      git rev-parse --is-inside-work-tree
      """

  Scenario: fix runs no tools of the disabled stack
    When executing "trident fix --show=verbose"
    Then it prints to STDERR
      """
      2 Markdown
      running 3 tasks
      """
    And it prints the lines matching
      """
      fix Markdown \(tikibase\)
      tikibase(.exe)? fix$
      """
    And it prints the lines matching
      """
      fix Markdown \(rumdl\)
      rumdl(.exe)? fmt one.md two.md$
      """
    And it does not print
      """
      JSON
      """
    And the exit code is 0
    And file "unformatted.json" is unchanged
    And it runs the Git commands
      """
      git rev-parse --is-inside-work-tree
      """

  Scenario: fix-unsafe runs no tools of the disabled stack
    When executing "trident fix-unsafe --show=verbose"
    Then it prints to STDERR
      """
      running 0 tasks
      """
    And it prints nothing to STDOUT
    And the exit code is 0
    And file "unformatted.json" is unchanged
    And it runs the Git commands
      """
      git rev-parse --is-inside-work-tree
      """

  Scenario: test runs no tests of the disabled stack
    When executing "trident test --show=verbose"
    Then it prints to STDERR
      """
      running 1 tasks
      """
    And it prints the lines
      """
      test Markdown (Markdown test)
      MARKDOWN TEST RAN
      """
    And it does not print
      """
      JSON TEST RAN
      """
    And the exit code is 0
    And it runs the Git commands
      """
      git rev-parse --is-inside-work-tree
      """
