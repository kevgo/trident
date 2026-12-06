Feature: lint YML

  Background:
    Given a file "run-that-app" with content
      """
      delete-empty-folders 0.0.2
      yamlfmt 0.21.0
      """

  Scenario: valid YML
    Given a file "main.yml" with unix newlines
      """
      key: value
      """
    When executing "trident lint --show=verbose"
    Then it prints to STDERR
      """
      running 0 tasks
      """
    And it prints nothing to STDOUT
    And the exit code is 0
    And file "main.yml" is unchanged
    And it runs the Git commands
      """
      git rev-parse --is-inside-work-tree
      """

  Scenario: unformatted YML
    Given a file "main.yml" with unix newlines
      """
      key:     value
      """
    When executing "trident lint --show=verbose"
    Then it prints to STDERR
      """
      running 0 tasks
      """
    And it prints nothing to STDOUT
    And the exit code is 0
    And file "main.yml" is unchanged
    And it runs the Git commands
      """
      git rev-parse --is-inside-work-tree
      """

  Scenario: invalid YML
    Given a file "main.yml" with unix newlines
      """
      key: "
      """
    When executing "trident lint --show=verbose"
    Then it prints to STDERR
      """
      running 0 tasks
      """
    And it prints nothing to STDOUT
    And the exit code is 0
    And file "main.yml" is unchanged
    And it runs the Git commands
      """
      git rev-parse --is-inside-work-tree
      """
