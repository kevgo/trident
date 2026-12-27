Feature: "trident lint --scope" selects which files to lint

  Background:
    Given a Git repository
    And a committed file "run-that-app" with content
      """
      delete-empty-folders 0.0.2
      rumdl 0.2.14
      """
    And a committed file "on-main.md" with content
      """
      #     Main
      """
    And I ran "git checkout -b feature"
    And a committed file "committed-on-branch.md" with content
      """
      #     Branch
      """
    And a file "untracked.md" with content
      """
      #     Untracked
      """

  Scenario: --scope=uncommitted lints only uncommitted files
    When executing "trident lint --scope=uncommitted --show=verbose"
    Then it prints to STDERR
      """
      1 Markdown
      running 2 tasks
      """
    And it prints the lines matching
      """
      lint Markdown \(rumdl\)
      rumdl(\.exe)? check untracked.md$
      untracked.md:1:2: \[MD019\] Multiple spaces \(5\) after # in heading \[\*\]
      """
    And it prints the lines matching
      """
      lint all \(git diff HEAD --check\)
      ^git diff HEAD --check$
      """
    And it does not print
      """
      committed-on-branch.md
      """
    And it does not print
      """
      on-main.md
      """
    And the exit code is 1
    And all files are unchanged
    And it runs the Git commands
      """
      git rev-parse --is-inside-work-tree
      git status --porcelain=v1 -z --no-renames --untracked-files=all
      git diff HEAD --check
      """

  Scenario: --scope=branch lints files changed on the current branch
    When executing "trident lint --scope=branch --show=verbose"
    Then it prints to STDERR
      """
      2 Markdown
      running 2 tasks
      """
    And it prints the lines matching
      """
      lint all \(git diff HEAD --check\)
      ^git diff HEAD --check$
      """
    And it prints the lines matching
      """
      lint Markdown \(rumdl\)
      rumdl(\.exe)? check committed-on-branch.md untracked.md$
      """
    And it prints the lines matching
      """
      rumdl(\.exe)? check committed-on-branch.md untracked.md$
      committed-on-branch.md:1:2: \[MD019\] Multiple spaces \(5\) after # in heading \[\*\]
      """
    And it prints the lines matching
      """
      rumdl(\.exe)? check committed-on-branch.md untracked.md$
      untracked.md:1:2: \[MD019\] Multiple spaces \(5\) after # in heading \[\*\]
      """
    And it prints the lines matching
      """
      lint all \(git diff HEAD --check\)
      ^git diff HEAD --check$
      """
    And it prints the lines matching
      """
      lint Markdown \(rumdl\)
      rumdl(\.exe)? check committed-on-branch.md untracked.md$
      """
    And it does not print
      """
      on-main.md
      """
    And the exit code is 1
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
      git diff HEAD --check
      """

  Scenario: --scope=all lints all files
    When executing "trident lint --scope=all --show=verbose"
    Then it prints to STDERR
      """
      3 Markdown
      running 2 tasks
      """
    And it prints the lines matching
      """
      lint all \(git diff HEAD --check\)
      ^git diff HEAD --check$
      """
    And it prints the lines matching
      """
      lint Markdown \(rumdl\)
      rumdl(\.exe)? check committed-on-branch.md on-main.md untracked.md$
      """
    And it prints the lines matching
      """
      committed-on-branch.md:1:2: \[MD019\] Multiple spaces \(5\) after # in heading \[\*\]
      """
    And it prints the lines matching
      """
      on-main.md:1:2: \[MD019\] Multiple spaces \(5\) after # in heading \[\*\]
      """
    And it prints the lines matching
      """
      untracked.md:1:2: \[MD019\] Multiple spaces \(5\) after # in heading \[\*\]
      """
    And it prints the lines matching
      """
      lint all \(git diff HEAD --check\)
      ^git diff HEAD --check$
      """
    And it prints the lines matching
      """
      lint Markdown \(rumdl\)
      rumdl(\.exe)? check committed-on-branch.md on-main.md untracked.md$
      """
    And the exit code is 1
    And all files are unchanged
    And it runs the Git commands
      """
      git rev-parse --is-inside-work-tree
      git diff HEAD --check
      """
