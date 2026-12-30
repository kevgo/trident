Feature: outside of a Git repository it checks all files

  Background:
    Given a committed file "run-that-app" with content
      """
      rumdl 0.2.14
      """

  Scenario: has files
    Given a file "main.md" with content
      """
      #     Broken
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

  Scenario: no files
    When executing "trident lint --show=verbose"
    Then it prints to STDERR
      """
      running 0 tasks
      """
    And it prints nothing to STDOUT
    And the exit code is 0
    And it runs the Git commands
      """
      git rev-parse --is-inside-work-tree
      """
