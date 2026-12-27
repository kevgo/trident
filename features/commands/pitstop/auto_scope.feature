Feature: "trident pitstop" chooses the smallest "--scope" based on the workspace state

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

  Scenario: on main branch, no uncommitted files
    When executing "trident pitstop --show=verbose"
    Then it prints to STDERR
      """
      1 Markdown
      running 4 tasks
      """
    And it prints the lines matching
      """
      fix all \(delete empty folders\)
      delete-empty-folders(\.exe)?$
      fix Markdown \(rumdl\)
      rumdl(\.exe)? fmt on-main.md$
      lint Markdown \(rumdl\)
      rumdl(\.exe)? check on-main.md$
      lint all \(git diff HEAD --check\)
      ^git diff HEAD --check$
      """
    And it prints the lines matching
      """
      fix all \(delete empty folders\)
      delete-empty-folders(\.exe)?$
      fix Markdown \(rumdl\)
      rumdl(\.exe)? fmt on-main.md$
      lint Markdown \(rumdl\)
      rumdl(\.exe)? check on-main.md$
      lint all \(git diff HEAD --check\)
      ^git diff HEAD --check$
      """
    And the exit code is 0
    And file "on-main.md" now has content
      """
      # Main
      """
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

  Scenario: on main branch, has uncommitted files
    And a file "untracked.md" with content
      """
      #     Untracked
      """
    When executing "trident pitstop --show=verbose"
    Then it prints to STDERR
      """
      1 Markdown
      running 4 tasks
      """
    And it prints the lines matching
      """
      fix all \(delete empty folders\)
      delete-empty-folders(\.exe)?$
      fix Markdown \(rumdl\)
      rumdl(\.exe)? fmt untracked.md$
      lint Markdown \(rumdl\)
      rumdl(\.exe)? check untracked.md$
      lint all \(git diff HEAD --check\)
      ^git diff HEAD --check$
      """
    And it prints the lines matching
      """
      fix all \(delete empty folders\)
      delete-empty-folders(\.exe)?$
      fix Markdown \(rumdl\)
      rumdl(\.exe)? fmt untracked.md$
      lint Markdown \(rumdl\)
      rumdl(\.exe)? check untracked.md$
      lint all \(git diff HEAD --check\)
      ^git diff HEAD --check$
      """
    And it does not print
      """
      on-main.md
      """
    And the exit code is 0
    And file "untracked.md" now has content
      """
      # Untracked
      """
    And file "on-main.md" is unchanged
    And it runs the Git commands
      """
      git rev-parse --is-inside-work-tree
      git status --porcelain=v1 -z --no-renames --untracked-files=all
      git diff HEAD --check
      """

  Scenario: on feature branch, branch has no commits, no uncommitted files,
    Given I ran "git checkout -b feature"
    When executing "trident pitstop --show=verbose"
    Then it prints to STDERR
      """
      1 Markdown
      running 4 tasks
      """
    And it prints the lines matching
      """
      fix all \(delete empty folders\)
      delete-empty-folders(\.exe)?$
      fix Markdown \(rumdl\)
      rumdl(\.exe)? fmt on-main.md$
      lint Markdown \(rumdl\)
      rumdl(\.exe)? check on-main.md$
      lint all \(git diff HEAD --check\)
      ^git diff HEAD --check$
      """
    And it prints the lines matching
      """
      fix all \(delete empty folders\)
      delete-empty-folders(\.exe)?$
      fix Markdown \(rumdl\)
      rumdl(\.exe)? fmt on-main.md$
      lint Markdown \(rumdl\)
      rumdl(\.exe)? check on-main.md$
      lint all \(git diff HEAD --check\)
      ^git diff HEAD --check$
      """
    And the exit code is 0
    And file "on-main.md" now has content
      """
      # Main
      """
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

  Scenario: on feature branch, branch has commits, no uncommitted files,
    Given I ran "git checkout -b feature"
    And a committed file "committed-on-branch.md" with content
      """
      #     Branch
      """
    When executing "trident pitstop --show=verbose"
    Then it prints to STDERR
      """
      1 Markdown
      running 4 tasks
      """
    And it prints the lines matching
      """
      fix all \(delete empty folders\)
      delete-empty-folders(\.exe)?$
      fix Markdown \(rumdl\)
      rumdl(\.exe)? fmt committed-on-branch.md$
      lint Markdown \(rumdl\)
      rumdl(\.exe)? check committed-on-branch.md$
      lint all \(git diff HEAD --check\)
      ^git diff HEAD --check$
      """
    And it prints the lines matching
      """
      fix all \(delete empty folders\)
      delete-empty-folders(\.exe)?$
      fix Markdown \(rumdl\)
      rumdl(\.exe)? fmt committed-on-branch.md$
      lint Markdown \(rumdl\)
      rumdl(\.exe)? check committed-on-branch.md$
      lint all \(git diff HEAD --check\)
      ^git diff HEAD --check$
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
      git diff HEAD --check
      """

  Scenario: on feature branch, branch has commits, has uncommitted files
    Given I ran "git checkout -b feature"
    And a committed file "committed-on-branch.md" with content
      """
      #     Branch
      """
    And a file "untracked.md" with content
      """
      #     Untracked
      """
    When executing "trident pitstop --show=verbose"
    Then it prints to STDERR
      """
      1 Markdown
      running 4 tasks
      """
    And it prints the lines matching
      """
      fix all \(delete empty folders\)
      delete-empty-folders(\.exe)?$
      fix Markdown \(rumdl\)
      rumdl(\.exe)? fmt untracked.md$
      lint Markdown \(rumdl\)
      rumdl(\.exe)? check untracked.md$
      lint all \(git diff HEAD --check\)
      ^git diff HEAD --check$
      """
    And it prints the lines matching
      """
      fix all \(delete empty folders\)
      delete-empty-folders(\.exe)?$
      fix Markdown \(rumdl\)
      rumdl(\.exe)? fmt untracked.md$
      lint Markdown \(rumdl\)
      rumdl(\.exe)? check untracked.md$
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
      git diff HEAD --check
      """
