Feature: "trident lint" correctly handles deleted files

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
        },
        "ignore-files": ["ignored.md"]
      }
      """
    And a committed file "removed.md" with content
      """
      # Removed
      """

  Scenario: unstaged deletion
    Given I delete file "removed.md"
    When executing "trident lint --show=verbose"
    Then it prints to STDERR
      """
      running 0 tasks
      """
    And it prints nothing to STDOUT
    And the exit code is 0
    And all files are unchanged
    And it runs the Git commands
      """
      git rev-parse --is-inside-work-tree
      git status --porcelain=v1 -z --no-renames --untracked-files=all
      """

  Scenario: staged deletion
    Given I delete file "removed.md"
    And I ran "git add -A"
    When executing "trident lint --show=verbose"
    Then it prints to STDERR
      """
      running 0 tasks
      """
    And it prints nothing to STDOUT
    And the exit code is 0
    And all files are unchanged
    And it runs the Git commands
      """
      git rev-parse --is-inside-work-tree
      git status --porcelain=v1 -z --no-renames --untracked-files=all
      """

  Scenario: unstaged deletion next to a changed file
    Given a file "unrelated.md" with content
      """
      #     Unrelated
      """
    And I delete file "removed.md"
    When executing "trident lint --show=verbose"
    Then it prints to STDERR
      """
      1 Markdown
      running 1 tasks
      """
    And it prints the block matching
      """
      lint Markdown \(rumdl\)
      .*rumdl(.exe)? check unrelated.md$
      unrelated.md:1:2: \[MD019\] Multiple spaces \(5\) after # in heading \[\*\]
      """
    And it does not print
      """
      removed.md
      """
    And the exit code is 1
    And all files are unchanged
    And it runs the Git commands
      """
      git rev-parse --is-inside-work-tree
      git status --porcelain=v1 -z --no-renames --untracked-files=all
      """

  Scenario: unstaged rename
    Given I rename file "removed.md" to "renamed.md"
    When executing "trident lint --show=verbose"
    Then it prints to STDERR
      """
      1 Markdown
      running 1 tasks
      """
    And it prints the block matching
      """
      lint Markdown \(rumdl\)
      .*rumdl(.exe)? check renamed.md$
      """
    And it does not print
      """
      removed.md
      """
    And the exit code is 0
    And all files are unchanged
    And it runs the Git commands
      """
      git rev-parse --is-inside-work-tree
      git status --porcelain=v1 -z --no-renames --untracked-files=all
      """

  Scenario: staged rename
    Given I rename file "removed.md" to "renamed.md"
    And I ran "git add -A"
    When executing "trident lint --show=verbose"
    Then it prints to STDERR
      """
      1 Markdown
      running 1 tasks
      """
    And it prints the block matching
      """
      lint Markdown \(rumdl\)
      .*rumdl(.exe)? check renamed.md$
      """
    And it does not print
      """
      removed.md
      """
    And the exit code is 0
    And all files are unchanged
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
    When executing "trident lint --show=verbose"
    Then it prints to STDERR
      """
      running 0 tasks
      """
    And it prints nothing to STDOUT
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
    When executing "trident lint --show=verbose"
    Then it prints to STDERR
      """
      running 0 tasks
      """
    And it prints nothing to STDOUT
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

  Scenario: committed rename
    Given I ran "git checkout -b feature"
    And I rename file "removed.md" to "renamed.md"
    And I ran "git add -A"
    And I ran "git commit -m rename"
    When executing "trident lint --show=verbose"
    Then it prints to STDERR
      """
      1 Markdown
      running 1 tasks
      """
    And it prints the block matching
      """
      lint Markdown \(rumdl\)
      .*rumdl(.exe)? check renamed.md$
      """
    And it does not print
      """
      removed.md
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

  Scenario: --scope=branch with a committed change to a file that was then deleted
    Given a committed file "untouched.md" with content
      """
      # Untouched
      """
    And I ran "git checkout -b feature"
    And I change file "removed.md" to
      """
      # Changed
      """
    And I ran "git add -A"
    And I ran "git commit -m change"
    And I delete file "removed.md"
    When executing "trident lint --scope=branch --show=verbose"
    Then it prints to STDERR
      """
      1 Markdown
      running 1 tasks
      """
    And it prints the block matching
      """
      lint Markdown \(rumdl\)
      .*rumdl(.exe)? check untouched.md$
      """
    And it does not print
      """
      removed.md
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

  Scenario: deletion of an ignored file
    Given a committed file "ignored.md" with content
      """
      # Ignored
      """
    And a committed file "untouched.md" with content
      """
      #     Untouched
      """
    And I delete file "ignored.md"
    When executing "trident lint --show=verbose"
    Then it prints to STDERR
      """
      running 0 tasks
      """
    And it prints nothing to STDOUT
    And the exit code is 0
    And all files are unchanged
    And it runs the Git commands
      """
      git rev-parse --is-inside-work-tree
      git status --porcelain=v1 -z --no-renames --untracked-files=all
      """

  Scenario: file removed from the index but kept in the workspace
    Given a committed file "kept.md" with content
      """
      # Kept
      """
    And I ran "git rm --cached --quiet kept.md"
    When executing "trident lint --show=verbose"
    Then it prints to STDERR
      """
      1 Markdown
      running 1 tasks
      """
    And it prints the block matching
      """
      lint Markdown \(rumdl\)
      .*rumdl(.exe)? check kept.md$
      """
    And the exit code is 0
    And all files are unchanged
    And it runs the Git commands
      """
      git rev-parse --is-inside-work-tree
      git status --porcelain=v1 -z --no-renames --untracked-files=all
      """
