@online
Feature: install all TOML tools

  Scenario: not installed
    Given a file "main.toml" with unix newlines
      """
      key =      "value"
      """
    When executing "trident fix --show=verbose"
    Then it prints the lines to STDERR
      """
      Talking to GitHub API (https://api.github.com/repos/tamasfe/taplo/releases/latest) ... ok
      """
    And it prints the lines matching
      """
      fix all \(delete empty folders\)
      delete-empty-folders(\.exe)?$
      fix TOML \(Taplo\)
      taplo(\.exe)? format main.toml$
      """
    And the exit code is 0
    And file "main.toml" now has content
      """
      key = "value"
      """
    And file "run-that-app" now has an additional line matching
      """
      delete-empty-folders \d+\.\d+\.\d+
      taplo \d+\.\d+\.\d+
      """
    And it runs the Git commands
      """
      git rev-parse --is-inside-work-tree
      """
