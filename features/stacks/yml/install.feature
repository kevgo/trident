@online
Feature: install all YML tools

  Scenario: not installed
    Given a file "main.yml" with unix newlines
      """
      key:     value
      """
    When executing "trident fix --show=verbose"
    Then it prints the lines matching
      """
      fix all \(delete empty folders\)
      delete-empty-folders(\.exe)?$
      fix YML \(yamlfmt\)
      yamlfmt(\.exe)? main.yml$
      """
    And the exit code is 0
    And file "main.yml" now has content
      """
      key: value
      """
    And file "run-that-app" now has an additional line matching
      """
      delete-empty-folders \d+\.\d+\.\d+
      yamlfmt \d+\.\d+\.\d+
      """
    And it runs the Git commands
      """
      git rev-parse --is-inside-work-tree
      """
