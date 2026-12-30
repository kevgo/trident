Feature: set the "verbose" output format via CLI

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
    When executing "trident lint --show=verbose"
    Then it prints to STDERR
      """
      1 Markdown
      running 1 tasks
      """
    And it prints the lines matching
      """
      lint Markdown \(rumdl\)
      rumdl check main.md$
      """
    And the exit code is 0
    And it runs the Git commands
      """
      git rev-parse --is-inside-work-tree
      """

  Scenario: some fail
    Given a file "main.md" with content
      """
      #     Hello
      """
    When executing "trident lint --show=verbose"
    Then it prints to STDERR
      """
      1 Markdown
      running 1 tasks
      """
    And it prints the lines matching
      """
      lint Markdown \(rumdl\)
      rumdl check main.md$
      main.md:1:2: \[MD019\] Multiple spaces \(5\) after # in heading
      """
    And the exit code is 1
    And it runs the Git commands
      """
      git rev-parse --is-inside-work-tree
      """
