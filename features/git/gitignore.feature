Feature: ignore files in .gitignore

  Scenario: all Python files are ignored
    Given a Git repository
    And a committed file "run-that-app" with content
      """
      delete-empty-folders 0.0.2
      rumdl 0.2.14
      """
    And a file ".gitignore" with content
      """
      *.md
      """
    And a file ".git/info/exclude" with content
      """
      this file must exist for the .gitignore detection to work
      """
    And a file "main.md" with content
      """
      #     Broken file that is gitignored
      """
    When executing "trident lint --show=verbose"
    Then it prints to STDERR
      """
      running 1 tasks
      """
    And it prints the block
      """
      lint all (git diff HEAD --check)
      git diff HEAD --check
      """
    And the exit code is 0
    And it runs the Git commands
      """
      git rev-parse --is-inside-work-tree
      git status --porcelain=v1 -z --no-renames --untracked-files=all
      git diff HEAD --check
      """
