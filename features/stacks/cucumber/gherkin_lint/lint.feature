Feature: lint Cucumber

  Background:
    Given a file "run-that-app" with content
      """
      delete-empty-folders 0.0.2
      gherkin-lint 4.2.4
      node 26.4.0
      """
    And a file ".gherkin-lintrc" with content
      """
      {
        "allowed-tags": [ "on", { "tags": ["@online"] } ],
        "file-name": [ "on", { "style": "snake_case" } ],
        "indentation": [
          "on",
          {
            "Feature": 0,
            "Background": 2,
            "Scenario": 2,
            "Step": 4,
            "Examples": 4,
            "example": 6,
            "given": 4,
            "when": 4,
            "then": 4,
            "and": 4,
            "but": 4,
            "feature tag": 0,
            "scenario tag": 2
          }
        ],
        "keywords-in-logical-order": "on",
        "new-line-at-eof": [ "on", "yes" ],
        "no-background-only-scenario": "on",
        "no-dupe-scenario-names": [ "on", "in-feature" ],
        "no-duplicate-tags": "on",
        "no-empty-background": "on",
        "no-empty-file": "on",
        "no-examples-in-scenarios": "on",
        "no-files-without-scenarios": "on",
        "no-homogenous-tags": "on",
        "no-multiple-empty-lines": "on",
        "no-partially-commented-tag-lines": "on",
        "no-scenario-outlines-without-examples": "on",
        "no-superfluous-tags": "on",
        "no-trailing-spaces": "on",
        "no-unnamed-features": "on",
        "no-unused-variables": "on",
        "one-space-between-tags": "on",
        "use-and": "on"
      }
      """

  Scenario: valid Cucumber
    Given a file "features/one.feature" with content
      """
      Feature: one

        Scenario: one
          Given a step
      """
    When executing "trident lint --show=verbose"
    Then it prints to STDERR
      """
      1 Cucumber
      running 1 tasks
      """
    And it prints the lines matching
      """
      lint Cucumber \(gherkin-lint\)
      gherkin-lint(\.cmd)?"? .?features[/\\]+one.feature.?$
      """
    And the exit code is 0
    And file "features/one.feature" is unchanged
    And it runs the Git commands
      """
      git rev-parse --is-inside-work-tree
      """

  Scenario: gherkin-lint receives only the selected feature files
    Given a file "trident.json" with content
      """
      {
        "applications": {
          "biome": { "enabled": false },
          "gherkin-lint": { "ignore-files": ["ignored.feature"] }
        }
      }
      """
    And a file "features/with spaces/one.feature" with content
      """
      Feature: one
      """
    And a file "features/with spaces/two.feature" with content
      """
      Feature: two
      """
    And a file "ignored.feature" with content
      """
      Feature: ignored
      """
    When executing "trident lint --show=verbose"
    Then it prints to STDERR
      """
      3 Cucumber
      running 1 tasks
      """
    And it prints the lines matching
      """
      lint Cucumber \(gherkin-lint\)
      sh -c .*gherkin-lint(\.cmd)?['"]? ['"]?features[/\\]+with spaces[/\\]+one.feature['"]? ['"]?features[/\\]+with spaces[/\\]+two.feature['"]+?$
      one\.feature
      two\.feature
      """
    And it does not print
      """
      ignored.feature
      """
    And the exit code is 1
    And all files are unchanged
    And it runs the Git commands
      """
      git rev-parse --is-inside-work-tree
      """

  Scenario: unformatted Cucumber
    Given a file "features/one.feature" with content
      """
      Feature: one

        Scenario: one
                  Given a step
      """
    When executing "trident lint --show=verbose"
    Then it prints to STDERR
      """
      1 Cucumber
      running 1 tasks
      """
    And it prints the lines matching
      """
      lint Cucumber \(gherkin-lint\)
      gherkin-lint(\.cmd)?"? .?features[/\\]+one.feature.?$
        4    Wrong indentation for "given", expected indentation level of 4, but got 12    indentation
      """
    And the exit code is 1
    And file "features/one.feature" is unchanged
    And it runs the Git commands
      """
      git rev-parse --is-inside-work-tree
      """

  Scenario: invalid Cucumber
    Given a file "features/one.feature" with content
      """
      Feat
      """
    When executing "trident lint --show=verbose"
    Then it prints to STDERR
      """
      1 Cucumber
      running 1 tasks
      """
    And it prints the lines matching
      """
      lint Cucumber \(gherkin-lint\)
      gherkin-lint(\.cmd)?"? .?features[/\\]+one.feature.?$
        1    \(1:1\): expected: #EOF, #Language, #TagLine, #FeatureLine, #Comment, #Empty, got 'Feat'    unexpected-error
      """
    And the exit code is 1
    And file "features/one.feature" is unchanged
    And it runs the Git commands
      """
      git rev-parse --is-inside-work-tree
      """
