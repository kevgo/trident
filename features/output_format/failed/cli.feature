Feature: set the "failed" output format via CLI

  Background:
    Given a file "run-that-app" with content
      """
      rumdl 0.2.14
      """

  Scenario: all pass
    Given a file "main.md" with content
      """
      # Hello
      """
    When executing "trident lint --show=failed"
    Then it prints nothing to STDERR
    And it prints nothing to STDOUT
    And the exit code is 0
    And it runs the Git commands
      """
      git rev-parse --is-inside-work-tree
      """

  Scenario: some fail
    Given a file "main.md" with content
      """
      #      Hello
      """
    When executing "trident lint --show=failed"
    Then it prints nothing to STDERR
    And it prints the block
      """
      main.md:1:2: [MD019] Multiple spaces (6) after # in heading [*]
      """
    And the exit code is 1
    And it runs the Git commands
      """
      git rev-parse --is-inside-work-tree
      """
