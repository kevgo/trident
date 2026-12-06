Feature: "trident test" runs the tests of the stacks that have changes

  Background:
    Given a Git repository
    And a committed file "trident.json" with content
      """
      {
        "stacks": {
          "markdown": {
            "test": [
              { "name": "text-runner", "command": "echo running Markdown tests" }
            ]
          },
          "rust": {
            "test": [
              { "name": "backend", "command": "echo running Rust tests" }
            ]
          },
          "typescript": {
            "test": [
              { "name": "frontend", "command": "echo running TypeScript tests" }
            ]
          }
        }
      }
      """
    And a committed file "main.rs" with content
      """
      // committed Rust code on main branch
      """
    And a committed file "main.ts" with content
      """
      // committed TypeScript code on main branch
      """
    And a committed file "README.md" with content
      """
      # committed Markdown code on main branch
      """

  Scenario: on main branch, no uncommitted files
    When executing "trident test --show=verbose"
    Then it prints to STDERR
      """
      running 3 tasks
      """
    And it prints the lines matching
      """
      test Markdown \(text-runner\)
      sh(\.exe)? -c 'echo running Markdown tests'$
      running Markdown tests
      """
    And it prints the lines matching
      """
      test Rust \(backend\)
      sh(\.exe)? -c 'echo running Rust tests'$
      running Rust tests
      """
    And it prints the lines matching
      """
      test TypeScript \(frontend\)
      sh(\.exe)? -c 'echo running TypeScript tests'$
      running TypeScript tests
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
      """

  Scenario: on main branch, has uncommitted files
    Given a file "uncommitted.rs" with content
      """
      // uncommitted Rust change on main branch
      """
    When executing "trident test --show=verbose"
    Then it prints to STDERR
      """
      running 1 tasks
      """
    And it prints the lines matching
      """
      test Rust \(backend\)
      sh(\.exe)? -c 'echo running Rust tests'$
      running Rust tests
      """
    And it does not print
      """
      running Markdown tests
      """
    And it does not print
      """
      running TypeScript tests
      """
    And the exit code is 0
    And it runs the Git commands
      """
      git rev-parse --is-inside-work-tree
      git status --porcelain=v1 -z --no-renames --untracked-files=all
      """

  Scenario: uncommitted files of multiple stacks
    Given a file "uncommitted.md" with content
      """
      # uncommitted Markdown change on main branch
      """
    And a file "uncommitted.rs" with content
      """
      // uncommitted Rust change on main branch
      """
    When executing "trident test --show=verbose"
    Then it prints to STDERR
      """
      running 2 tasks
      """
    And it prints the lines matching
      """
      test Markdown \(text-runner\)
      sh(\.exe)? -c 'echo running Markdown tests'$
      running Markdown tests
      """
    And it prints the lines matching
      """
      test Rust \(backend\)
      sh(\.exe)? -c 'echo running Rust tests'$
      running Rust tests
      """
    And it does not print
      """
      running TypeScript tests
      """
    And the exit code is 0
    And it runs the Git commands
      """
      git rev-parse --is-inside-work-tree
      git status --porcelain=v1 -z --no-renames --untracked-files=all
      """

  Scenario: uncommitted files of a stack without tests
    Given a file "uncommitted.py" with content
      """
      # uncommitted Python change on main branch
      """
    When executing "trident test --show=verbose"
    Then it prints to STDERR
      """
      running 0 tasks
      """
    And it prints nothing to STDOUT
    And the exit code is 0
    And it runs the Git commands
      """
      git rev-parse --is-inside-work-tree
      git status --porcelain=v1 -z --no-renames --untracked-files=all
      """

  Scenario: on feature branch, branch has no commits, no uncommitted files
    Given I ran "git checkout -b feature"
    When executing "trident test --show=verbose"
    Then it prints to STDERR
      """
      running 3 tasks
      """
    And it prints the lines matching
      """
      test Markdown \(text-runner\)
      sh(\.exe)? -c 'echo running Markdown tests'$
      running Markdown tests
      """
    And it prints the lines matching
      """
      test Rust \(backend\)
      sh(\.exe)? -c 'echo running Rust tests'$
      running Rust tests
      """
    And it prints the lines matching
      """
      test TypeScript \(frontend\)
      sh(\.exe)? -c 'echo running TypeScript tests'$
      running TypeScript tests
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
      """

  Scenario: on feature branch, branch has commits, no uncommitted files
    Given I ran "git checkout -b feature"
    And a committed file "branch.ts" with content
      """
      // committed TypeScript change on feature branch
      """
    When executing "trident test --show=verbose"
    Then it prints to STDERR
      """
      running 1 tasks
      """
    And it prints the lines matching
      """
      test TypeScript \(frontend\)
      sh(\.exe)? -c 'echo running TypeScript tests'$
      running TypeScript tests
      """
    And it does not print
      """
      running Markdown tests
      """
    And it does not print
      """
      running Rust tests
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
      """

  Scenario: on feature branch, branch has commits, has uncommitted files
    Given I ran "git checkout -b feature"
    And a committed file "branch.ts" with content
      """
      // committed TypeScript change on feature branch
      """
    And a file "uncommitted.md" with content
      """
      # uncommitted Markdown change on feature branch
      """
    When executing "trident test --show=verbose"
    Then it prints to STDERR
      """
      running 1 tasks
      """
    And it prints the lines matching
      """
      test Markdown \(text-runner\)
      sh(\.exe)? -c 'echo running Markdown tests'$
      running Markdown tests
      """
    And it does not print
      """
      running Rust tests
      """
    And it does not print
      """
      running TypeScript tests
      """
    And the exit code is 0
    And it runs the Git commands
      """
      git rev-parse --is-inside-work-tree
      git status --porcelain=v1 -z --no-renames --untracked-files=all
      """

  Scenario: --scope=all overrides the inferred scope
    Given a file "uncommitted.rs" with content
      """
      // uncommitted Rust change on main branch
      """
    When executing "trident test --scope=all --show=verbose"
    Then it prints to STDERR
      """
      running 3 tasks
      """
    And it prints the lines matching
      """
      test Markdown \(text-runner\)
      sh(\.exe)? -c 'echo running Markdown tests'$
      running Markdown tests
      """
    And it prints the lines matching
      """
      test Rust \(backend\)
      sh(\.exe)? -c 'echo running Rust tests'$
      running Rust tests
      """
    And it prints the lines matching
      """
      test TypeScript \(frontend\)
      sh(\.exe)? -c 'echo running TypeScript tests'$
      running TypeScript tests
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
      """

  Scenario: --scope=branch includes committed and uncommitted changes
    Given I ran "git checkout -b feature"
    And a committed file "branch.ts" with content
      """
      // committed TypeScript change on feature branch
      """
    And a file "uncommitted.md" with content
      """
      # uncommitted Markdown change on feature branch
      """
    When executing "trident test --scope=branch --show=verbose"
    Then it prints to STDERR
      """
      running 2 tasks
      """
    And it prints the lines matching
      """
      test Markdown \(text-runner\)
      sh(\.exe)? -c 'echo running Markdown tests'$
      running Markdown tests
      """
    And it prints the lines matching
      """
      test TypeScript \(frontend\)
      sh(\.exe)? -c 'echo running TypeScript tests'$
      running TypeScript tests
      """
    And it does not print
      """
      running Rust tests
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
      """

  Scenario: --scope=uncommitted without uncommitted changes
    When executing "trident test --scope=uncommitted --show=verbose"
    Then it prints to STDERR
      """
      running 0 tasks
      """
    And it prints nothing to STDOUT
    And the exit code is 0
    And it runs the Git commands
      """
      git rev-parse --is-inside-work-tree
      git status --porcelain=v1 -z --no-renames --untracked-files=all
      """

  Scenario: unstaged deletion
    Given I delete file "main.rs"
    When executing "trident test --show=verbose"
    Then it prints to STDERR
      """
      running 1 tasks
      """
    And it prints the lines matching
      """
      test Rust \(backend\)
      sh(\.exe)? -c 'echo running Rust tests'$
      running Rust tests
      """
    And the exit code is 0
    And it runs the Git commands
      """
      git rev-parse --is-inside-work-tree
      git status --porcelain=v1 -z --no-renames --untracked-files=all
      """

  Scenario: staged deletion
    Given I ran "git rm main.rs"
    When executing "trident test --show=verbose"
    Then it prints to STDERR
      """
      running 1 tasks
      """
    And it prints the lines matching
      """
      test Rust \(backend\)
      sh(\.exe)? -c 'echo running Rust tests'$
      running Rust tests
      """
    And the exit code is 0
    And it runs the Git commands
      """
      git rev-parse --is-inside-work-tree
      git status --porcelain=v1 -z --no-renames --untracked-files=all
      """

  Scenario: uncommitted deletion together with an uncommitted change in another stack
    Given I ran "git rm main.rs"
    And a file "uncommitted.md" with content
      """
      # uncommitted Markdown change on main branch
      """
    When executing "trident test --show=verbose"
    Then it prints to STDERR
      """
      running 2 tasks
      """
    And it prints the lines matching
      """
      test Markdown \(text-runner\)
      sh(\.exe)? -c 'echo running Markdown tests'$
      running Markdown tests
      """
    And it prints the lines matching
      """
      test Rust \(backend\)
      sh(\.exe)? -c 'echo running Rust tests'$
      running Rust tests
      """
    And the exit code is 0
    And it runs the Git commands
      """
      git rev-parse --is-inside-work-tree
      git status --porcelain=v1 -z --no-renames --untracked-files=all
      """

  Scenario: uncommitted deletion takes priority over the committed changes on the branch
    Given I ran "git checkout -b feature"
    And a committed file "branch.ts" with content
      """
      // committed TypeScript change on feature branch
      """
    And I ran "git rm main.rs"
    When executing "trident test --show=verbose"
    Then it prints to STDERR
      """
      running 1 tasks
      """
    And it prints the lines matching
      """
      test Rust \(backend\)
      sh(\.exe)? -c 'echo running Rust tests'$
      running Rust tests
      """
    And the exit code is 0
    And it runs the Git commands
      """
      git rev-parse --is-inside-work-tree
      git status --porcelain=v1 -z --no-renames --untracked-files=all
      """

  Scenario: branch only deletes a file
    Given I ran "git checkout -b feature"
    And I ran "git rm main.rs"
    And I ran "git commit --message=delete"
    When executing "trident test --show=verbose"
    Then it prints to STDERR
      """
      running 1 tasks
      """
    And it prints the lines matching
      """
      test Rust \(backend\)
      sh(\.exe)? -c 'echo running Rust tests'$
      running Rust tests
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
      """

  Scenario: branch deletes a file and changes another stack
    Given I ran "git checkout -b feature"
    And I ran "git rm main.rs"
    And I ran "git commit --message=delete"
    And a committed file "branch.ts" with content
      """
      // committed TypeScript change on feature branch
      """
    When executing "trident test --show=verbose"
    Then it prints to STDERR
      """
      running 2 tasks
      """
    And it prints the lines matching
      """
      test Rust \(backend\)
      sh(\.exe)? -c 'echo running Rust tests'$
      running Rust tests
      """
    And it prints the lines matching
      """
      test TypeScript \(frontend\)
      sh(\.exe)? -c 'echo running TypeScript tests'$
      running TypeScript tests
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
      """

  Scenario: file added and deleted on the same branch
    Given I ran "git checkout -b feature"
    And a committed file "branch.ts" with content
      """
      // committed TypeScript change on feature branch
      """
    And a committed file "temp.rs" with content
      """
      // committed Rust change on feature branch
      """
    And I ran "git rm temp.rs"
    And I ran "git commit --message=delete"
    When executing "trident test --show=verbose"
    Then it prints to STDERR
      """
      running 1 tasks
      """
    And it prints the lines matching
      """
      test TypeScript \(frontend\)
      sh(\.exe)? -c 'echo running TypeScript tests'$
      running TypeScript tests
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
      """

  Scenario: staged rename into another stack
    Given I ran "git mv main.rs renamed.md"
    When executing "trident test --show=verbose"
    Then it prints to STDERR
      """
      running 2 tasks
      """
    And it prints the lines matching
      """
      test Markdown \(text-runner\)
      sh(\.exe)? -c 'echo running Markdown tests'$
      running Markdown tests
      """
    And it prints the lines matching
      """
      test Rust \(backend\)
      sh(\.exe)? -c 'echo running Rust tests'$
      running Rust tests
      """
    And the exit code is 0
    And it runs the Git commands
      """
      git rev-parse --is-inside-work-tree
      git status --porcelain=v1 -z --no-renames --untracked-files=all
      """

  Scenario: committed rename into another stack
    Given I ran "git checkout -b feature"
    And I ran "git mv main.rs renamed.md"
    And I ran "git commit --message=rename"
    When executing "trident test --show=verbose"
    Then it prints to STDERR
      """
      running 2 tasks
      """
    And it prints the lines matching
      """
      test Markdown \(text-runner\)
      sh(\.exe)? -c 'echo running Markdown tests'$
      running Markdown tests
      """
    And it prints the lines matching
      """
      test Rust \(backend\)
      sh(\.exe)? -c 'echo running Rust tests'$
      running Rust tests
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
      """

  Scenario: --scope=uncommitted ignores deletions committed on the branch
    Given I ran "git checkout -b feature"
    And I ran "git rm main.rs"
    And I ran "git commit --message=delete"
    When executing "trident test --scope=uncommitted --show=verbose"
    Then it prints to STDERR
      """
      running 0 tasks
      """
    And it prints nothing to STDOUT
    And the exit code is 0
    And it runs the Git commands
      """
      git rev-parse --is-inside-work-tree
      git status --porcelain=v1 -z --no-renames --untracked-files=all
      """

  Scenario: --scope=branch includes uncommitted deletions
    Given I ran "git checkout -b feature"
    And I ran "git rm main.rs"
    When executing "trident test --scope=branch --show=verbose"
    Then it prints to STDERR
      """
      running 1 tasks
      """
    And it prints the lines matching
      """
      test Rust \(backend\)
      sh(\.exe)? -c 'echo running Rust tests'$
      running Rust tests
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
      """

  Scenario: --scope=all runs the tests of a stack whose last file was deleted
    Given I ran "git rm main.rs"
    When executing "trident test --scope=all --show=verbose"
    Then it prints to STDERR
      """
      running 3 tasks
      """
    And it prints the lines matching
      """
      test Rust \(backend\)
      sh(\.exe)? -c 'echo running Rust tests'$
      running Rust tests
      """
    And it prints the lines matching
      """
      test Markdown \(text-runner\)
      sh(\.exe)? -c 'echo running Markdown tests'$
      """
    And it prints the lines matching
      """
      test TypeScript \(frontend\)
      sh(\.exe)? -c 'echo running TypeScript tests'$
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
      """
