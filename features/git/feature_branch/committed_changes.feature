Feature: on a feature branch it processes only the changes on that branch

  Background:
    Given a Git repository
    And a committed file "run-that-app" with content
      """
      rumdl 0.2.14
      """
    And a committed file "main.md" with content
      """
      #     Broken file on the main branch
      """
    And I ran "git checkout -b feature"

  Scenario: committed changes
    And a committed file "branch.md" with content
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
      rumdl check branch.md$
      branch.md:1:2: \[MD019\] Multiple spaces \(5\) after # in heading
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
    And a file "branch.md" with content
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
      rumdl check branch.md$
      branch.md:1:2: \[MD019\] Multiple spaces \(5\) after # in heading
      """
    And the exit code is 1
    And it runs the Git commands
      """
      git rev-parse --is-inside-work-tree
      git status --porcelain=v1 -z --no-renames --untracked-files=all
      git diff HEAD --check
      """
  # TODO: it should not run any tasks on an empty branch

  Scenario: empty branch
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
      rumdl check main.md$
      main.md:1:2: \[MD019\] Multiple spaces \(5\) after # in heading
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
