Feature: on the main branch it processes all changes

  Background:
    Given a Git repository
    And a committed file "run-that-app" with content
      """
      rumdl 0.2.14
      """

  Scenario: committed changes
    And a committed file "changed.md" with content
      """
      #     Hello
      """
    When executing "trident lint --show=verbose"
    Then it prints to STDERR
      """
      1 Markdown
      running 2 tasks
      """
    And it prints the block
      """
      lint all (git diff HEAD --check)
      git diff HEAD --check
      """
    And it prints the lines matching
      """
      lint Markdown \(rumdl\)
      rumdl check changed.md$
      changed.md:1:2: \[MD019\] Multiple spaces \(5\) after # in heading
      """
    And the exit code is 1
    And it runs the Git commands
      """
      git rev-parse --is-inside-work-tree
      git status --porcelain=v1 -z --no-renames --untracked-files=all
      git town config get-parent
      git symbolic-ref --short refs/remotes/origin/HEAD
      git rev-parse --verify --quiet refs/heads/main
      git merge-base HEAD main
      git diff -z --name-status --no-renames {SHA}...HEAD
      git diff HEAD --check
      """

  Scenario: uncommitted changes
    And a file "changed.md" with content
      """
      #     Hello
      """
    When executing "trident lint --show=verbose"
    Then it prints to STDERR
      """
      1 Markdown
      running 2 tasks
      """
    And it prints the block
      """
      lint all (git diff HEAD --check)
      git diff HEAD --check
      """
    And it prints the lines matching
      """
      lint Markdown \(rumdl\)
      rumdl check changed.md$
      changed.md:1:2: \[MD019\] Multiple spaces \(5\) after # in heading
      """
    And the exit code is 1
    And it runs the Git commands
      """
      git rev-parse --is-inside-work-tree
      git status --porcelain=v1 -z --no-renames --untracked-files=all
      git diff HEAD --check
      """

  Scenario: empty branch
    When executing "trident lint --show=verbose"
    Then it prints to STDERR
      """
      running 1 tasks
      """
    And it prints
      """
      lint all (git diff HEAD --check)
      git diff HEAD --check
      """
    And the exit code is 0
    And it runs the Git commands
      """
      git rev-parse --is-inside-work-tree
      git status --porcelain=v1 -z --no-renames --untracked-files=all
      git town config get-parent
      git symbolic-ref --short refs/remotes/origin/HEAD
      git rev-parse --verify --quiet refs/heads/main
      git merge-base HEAD main
      git diff -z --name-status --no-renames {SHA}...HEAD
      git diff HEAD --check
      """
