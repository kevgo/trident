Feature: "trident postedit" lints all files outside a Git repository

  Scenario: not a Git repository
    Given a file "run-that-app" with content
      """
      delete-empty-folders 0.0.2
      rumdl 0.2.14
      """
    And a file "main.md" with content
      """
      text
      """
    When executing "trident postedit --show=verbose"
    Then it prints to STDERR
      """
      1 Markdown
      running 1 tasks
      """
    And it prints the lines matching
      """
      lint Markdown \(rumdl\)
      rumdl(\.exe)? check main.md$
      main.md:1:1: \[MD041\] First line in file should be a level 1 heading
      """
    And the exit code is 1
    And file "main.md" is unchanged
    And it runs the Git commands
      """
      git rev-parse --is-inside-work-tree
      """
