Feature: "trident ci" correctly handles deleted files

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
      #     Removed
      """

  Scenario: --scope=uncommitted, uncommitted deletion
    Given I delete file "removed.md"
    When executing "trident ci --scope=uncommitted --show=verbose"
    Then it prints the lines to STDERR
      """
      1 Markdown
      running 1 tasks
      """
    And it prints the lines matching
      """
      lint Markdown \(rumdl\)
      rumdl(\.exe)? check unrelated.md$
      unrelated.md:1:2: \[MD019\] Multiple spaces \(5\) after # in heading \[\*\]
      """
    And it does not print
      """
      fix Markdown
      """
    And the exit code is 1
    And all files are unchanged
    And it runs the Git commands
      """
      git rev-parse --is-inside-work-tree
      git diff HEAD --color
      git status --porcelain=v1 -z --no-renames --untracked-files=all
      """

  Scenario: --scope=branch, committed deletion
    Given I ran "git checkout -b feature"
    And I delete file "removed.md"
    And I ran "git add -A"
    And I ran "git commit -m delete"
    When executing "trident ci --scope=branch --show=verbose"
    Then it prints the lines to STDERR
      """
      1 Markdown
      running 1 tasks
      """
    And it prints the lines matching
      """
      lint Markdown \(rumdl\)
      rumdl(\.exe)? check unrelated.md$
      unrelated.md:1:2: \[MD019\] Multiple spaces \(5\) after # in heading \[\*\]
      """
    And it does not print
      """
      fix Markdown
      """
    And the exit code is 1
    And all files are unchanged
    And it runs the Git commands
      """
      git rev-parse --is-inside-work-tree
      git diff HEAD --color
      git status --porcelain=v1 -z --no-renames --untracked-files=all
      git town config get-parent
      git symbolic-ref --short refs/remotes/origin/HEAD
      git rev-parse --verify --quiet refs/heads/main
      git merge-base HEAD main
      git diff -z --name-status --no-renames {SHA}...HEAD
      """

  Scenario: --scope=uncommitted with an uncommitted rename
    Given I rename file "removed.md" to "renamed.md"
    When executing "trident ci --scope=uncommitted --show=verbose"
    Then it prints the lines to STDERR
      """
      2 Markdown
      running 2 tasks
      """
    And it prints the lines matching
      """
      fix Markdown \(rumdl\)
      rumdl(\.exe)? fmt renamed.md$
      renamed.md:1:2: \[MD019\] Multiple spaces \(5\) after # in heading \[fixed\]
      """
    And it prints the lines matching
      """
      lint Markdown \(rumdl\)
      rumdl(\.exe)? check renamed.md unrelated.md$
      unrelated.md:1:2: \[MD019\] Multiple spaces \(5\) after # in heading \[\*\]
      """
    And the exit code is 1
    And file "renamed.md" now has content
      """
      # Removed
      """
    And file "unrelated.md" is unchanged
    And it runs the Git commands
      """
      git rev-parse --is-inside-work-tree
      git diff HEAD --color
      git status --porcelain=v1 -z --no-renames --untracked-files=all
      """
