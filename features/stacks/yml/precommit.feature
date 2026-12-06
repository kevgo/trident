Feature: precommit YML

  Background:
    Given a Git repository
    And a file "run-that-app" with content
      """
      delete-empty-folders 0.0.2
      yamlfmt 0.21.0
      """

  Scenario: valid YML
    Given a file "main.yml" with content
      """
      key: value
      """
    And I ran "git add main.yml"
    When executing "trident precommit --show=verbose"
    Then it prints to STDERR
      """
      1 YML
      running 2 tasks
      """
    And it prints the lines matching
      """
      fix all \(delete empty folders\)
      delete-empty-folders(\.exe)?$
      fix YML \(yamlfmt\)
      yamlfmt(\.exe)? main.yml$
      """
    And the exit code is 0
    And file "main.yml" is unchanged
    And it runs the Git commands
      """
      git rev-parse --is-inside-work-tree
      git status --porcelain=v1 -z --no-renames
      """

  Scenario: unformatted YML
    Given a file "main.yml" with unix newlines
      """
      key:     value
      """
    And a file "other.yml" with unix newlines
      """
      key:     other
      """
    And I ran "git add main.yml other.yml"
    When executing "trident precommit --show=verbose"
    Then it prints to STDERR
      """
      2 YML
      running 2 tasks
      """
    And it prints the lines matching
      """
      fix all \(delete empty folders\)
      delete-empty-folders(\.exe)?$
      fix YML \(yamlfmt\)
      yamlfmt(\.exe)? main.yml other.yml$
      """
    And the exit code is 0
    And file "main.yml" now has content
      """
      key: value
      """
    And file "other.yml" now has content
      """
      key: other
      """
    And it runs the Git commands
      """
      git rev-parse --is-inside-work-tree
      git status --porcelain=v1 -z --no-renames
      git add -- main.yml other.yml
      """

  Scenario: invalid YML
    Given a file "main.yml" with unix newlines
      """
      key: "
      """
    And I ran "git add main.yml"
    When executing "trident precommit --show=verbose"
    Then it prints to STDERR
      """
      1 YML
      running 2 tasks
      """
    And it prints the lines matching
      """
      fix all \(delete empty folders\)
      delete-empty-folders(\.exe)?$
      fix YML \(yamlfmt\)
      yamlfmt(\.exe)? main.yml$
      main.yml: yaml: line 2: found unexpected end of stream
      """
    And the exit code is 0
    And file "main.yml" is unchanged
    And it runs the Git commands
      """
      git rev-parse --is-inside-work-tree
      git status --porcelain=v1 -z --no-renames
      """
