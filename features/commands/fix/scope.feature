Feature: "trident fix --scope" selects which files to format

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

  Scenario: --scope=uncommitted formats only uncommitted files
    When executing "trident fix --scope=uncommitted --show=verbose"
    Then it prints to STDERR
      """
      1 Markdown
      running 2 tasks
      """
    And it prints the lines matching
      """
      fix all \(delete empty folders\)
      delete-empty-folders(\.exe)?$
      fix Markdown \(rumdl\)
      rumdl(\.exe)? fmt untracked.md$
      untracked.md:1:2: \[MD019\] Multiple spaces \(5\) after # in heading \[fixed\]
      """
    And it does not print
      """
      committed-on-branch.md
      """
    And the exit code is 0
    And file "untracked.md" now has content
      """
      # Untracked
      """
    And file "committed-on-branch.md" is unchanged
    And file "on-main.md" is unchanged
    And it runs the Git commands
      """
      git rev-parse --is-inside-work-tree
      git status --porcelain=v1 -z --no-renames --untracked-files=all
      """

  Scenario: --scope=branch formats files changed on the current branch
    When executing "trident fix --scope=branch --show=verbose"
    Then it prints to STDERR
      """
      2 Markdown
      running 2 tasks
      """
    And it prints the block
      """
      committed-on-branch.md:1:2: [MD019] Multiple spaces (5) after # in heading [fixed]
      """
    And it prints the block
      """
      untracked.md:1:2: [MD019] Multiple spaces (5) after # in heading [fixed]
      """
    And it prints the lines matching
      """
      fix all \(delete empty folders\)
      delete-empty-folders(\.exe)?$
      fix Markdown \(rumdl\)
      rumdl(\.exe)? fmt committed-on-branch.md untracked.md$
      """
    And it does not print
      """
      on-main.md
      """
    And the exit code is 0
    And file "committed-on-branch.md" now has content
      """
      # Branch
      """
    And file "untracked.md" now has content
      """
      # Untracked
      """
    And file "on-main.md" is unchanged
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

  Scenario: --scope=all formats all files
    When executing "trident fix --scope=all --show=verbose"
    Then it prints to STDERR
      """
      3 Markdown
      running 2 tasks
      """
    And it prints the block
      """
      committed-on-branch.md:1:2: [MD019] Multiple spaces (5) after # in heading [fixed]
      """
    And it prints the block
      """
      untracked.md:1:2: [MD019] Multiple spaces (5) after # in heading [fixed]
      """
    And it prints the block
      """
      on-main.md:1:2: [MD019] Multiple spaces (5) after # in heading [fixed]
      """
    And it prints the lines matching
      """
      fix all \(delete empty folders\)
      delete-empty-folders(\.exe)?$
      fix Markdown \(rumdl\)
      rumdl(\.exe)? fmt committed-on-branch.md on-main.md untracked.md$
      """
    And the exit code is 0
    And file "committed-on-branch.md" now has content
      """
      # Branch
      """
    And file "on-main.md" now has content
      """
      # Main
      """
    And file "untracked.md" now has content
      """
      # Untracked
      """
    And it runs the Git commands
      """
      git rev-parse --is-inside-work-tree
      """
