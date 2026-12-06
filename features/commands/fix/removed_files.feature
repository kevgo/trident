Feature: "trident fix" correctly handles deleted files

  Background:
    Given a Git repository
    And a committed file "run-that-app" with content
      """
      rumdl 0.2.14
      """
    And a committed file "trident.json" with content
      """
      {
        "applications": {
          "biome": { "enabled": false },
          "delete-empty-folders": { "enabled": false },
          "git-diff-check": { "enabled": false }
        }
      }
      """
    And a committed file "unrelated.md" with content
      """
      #     Unrelated
      """
    And a committed file "removed.md" with content
      """
      # Removed
      """

  Scenario: uncommitted deletion
    Given I delete file "removed.md"
    When executing "trident fix --show=verbose"
    Then it prints to STDERR
      """
      running 0 tasks
      """
    And it prints nothing to STDOUT
    And it does not print
      """
      fix Markdown
      """
    And the exit code is 0
    And all files are unchanged
    And it runs the Git commands
      """
      git rev-parse --is-inside-work-tree
      git status --porcelain=v1 -z --no-renames --untracked-files=all
      """

  Scenario: uncommitted deletion next to a changed file
    Given a file "untracked.md" with content
      """
      #     Untracked
      """
    And I delete file "removed.md"
    When executing "trident fix --show=verbose"
    Then it prints to STDERR
      """
      1 Markdown
      running 1 tasks
      """
    And it prints the block matching
      """
      fix Markdown \(rumdl\)
      .*rumdl(.exe)? fmt untracked.md$
      untracked.md:1:2: \[MD019\] Multiple spaces \(5\) after # in heading \[fixed\]
      """
    And it does not print
      """
      removed.md
      """
    And it does not print
      """
      unrelated.md
      """
    And the exit code is 0
    And file "untracked.md" now has content
      """
      # Untracked
      """
    And file "unrelated.md" is unchanged
    And it runs the Git commands
      """
      git rev-parse --is-inside-work-tree
      git status --porcelain=v1 -z --no-renames --untracked-files=all
      """

  Scenario: staged rename
    Given I change file "removed.md" to
      """
      #     Removed
      """
    And I ran "git add -A"
    And I ran "git commit -m change"
    And I rename file "removed.md" to "renamed.md"
    And I ran "git add -A"
    When executing "trident fix --show=verbose"
    Then it prints to STDERR
      """
      1 Markdown
      running 1 tasks
      """
    And it prints the lines matching
      """
      fix Markdown \(rumdl\)
      rumdl(.exe)? fmt renamed.md$
      """
    And it does not print
      """
      unrelated.md
      """
    And the exit code is 0
    And file "renamed.md" now has content
      """
      # Removed
      """
    And file "unrelated.md" is unchanged
    And file "removed.md" does not exist
    And it runs the Git commands
      """
      git rev-parse --is-inside-work-tree
      git status --porcelain=v1 -z --no-renames --untracked-files=all
      """

  Scenario: staged change to a file that was then deleted
    Given I change file "removed.md" to
      """
      # Changed
      """
    And I ran "git add -A"
    And I delete file "removed.md"
    When executing "trident fix --show=verbose"
    Then it prints to STDERR
      """
      running 0 tasks
      """
    And it prints nothing to STDOUT
    And it does not print
      """
      fix Markdown
      """
    And the exit code is 0
    And all files are unchanged
    And it runs the Git commands
      """
      git rev-parse --is-inside-work-tree
      git status --porcelain=v1 -z --no-renames --untracked-files=all
      """

  Scenario: deletion committed on the feature branch
    Given I ran "git checkout -b feature"
    And I delete file "removed.md"
    And I ran "git add -A"
    And I ran "git commit -m delete"
    When executing "trident fix --show=verbose"
    Then it prints to STDERR
      """
      running 0 tasks
      """
    And it prints nothing to STDOUT
    And it does not print
      """
      fix Markdown
      """
    And the exit code is 0
    And all files are unchanged
    And it runs the Git commands
      """
      git rev-parse --is-inside-work-tree
      git status --porcelain=v1 -z --no-renames --untracked-files=all
      git town config get-parent
      git symbolic-ref --short refs/remotes/origin/HEAD
      git rev-parse --verify --quiet refs/heads/main
      git merge-base HEAD main
      git diff -z --name-status --no-renames {SHA}...HEAD
      """

  Scenario: --scope=branch with a committed deletion next to a committed change
    Given I ran "git checkout -b feature"
    And a committed file "on-branch.md" with content
      """
      #     Branch
      """
    And I delete file "removed.md"
    And I ran "git add -A"
    And I ran "git commit -m delete"
    When executing "trident fix --scope=branch --show=verbose"
    Then it prints to STDERR
      """
      1 Markdown
      running 1 tasks
      """
    And it prints the lines matching
      """
      fix Markdown \(rumdl\)
      rumdl(.exe)? fmt on-branch.md$
      """
    And it does not print
      """
      unrelated.md
      """
    And the exit code is 0
    And file "on-branch.md" now has content
      """
      # Branch
      """
    And file "unrelated.md" is unchanged
    And it runs the Git commands
      """
      git rev-parse --is-inside-work-tree
      git status --porcelain=v1 -z --no-renames --untracked-files=all
      git town config get-parent
      git symbolic-ref --short refs/remotes/origin/HEAD
      git rev-parse --verify --quiet refs/heads/main
      git merge-base HEAD main
      git diff -z --name-status --no-renames {SHA}...HEAD
      """

  Scenario: --scope=branch with a committed deletion of a file that was then recreated
    Given I ran "git checkout -b feature"
    And I delete file "removed.md"
    And I ran "git add -A"
    And I ran "git commit -m delete"
    And a file "removed.md" with content
      """
      #     Recreated
      """
    When executing "trident fix --scope=branch --show=verbose"
    Then it prints to STDERR
      """
      1 Markdown
      running 1 tasks
      """
    And it prints the lines matching
      """
      fix Markdown \(rumdl\)
      rumdl(.exe)? fmt removed.md$
      """
    And the exit code is 0
    And file "removed.md" now has content
      """
      # Recreated
      """
    And file "unrelated.md" is unchanged
    And it runs the Git commands
      """
      git rev-parse --is-inside-work-tree
      git status --porcelain=v1 -z --no-renames --untracked-files=all
      git town config get-parent
      git symbolic-ref --short refs/remotes/origin/HEAD
      git rev-parse --verify --quiet refs/heads/main
      git merge-base HEAD main
      git diff -z --name-status --no-renames {SHA}...HEAD
      """
