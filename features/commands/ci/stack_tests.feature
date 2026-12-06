Feature: "trident ci" runs stack-specific tests

  Background:
    Given a Git repository
    And a committed file "run-that-app" with content
      """
      delete-empty-folders 0.0.2
      """
    And a committed file "trident.json" with content
      """
      {
        "applications": {
          "biome": { "enabled": false },
          "rumdl": { "enabled": false }
        },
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
      // Rust code
      """
    And a committed file "main.ts" with content
      """
      // TypeScript code
      """
    And a committed file "README.md" with content
      """
      # Markdown code
      """
    And I ran "git checkout -b feature"
    And a committed file "branch.ts" with content
      """
      // TypeScript code
      """

  Scenario: runs the tests of all stacks by default
    When executing "trident ci --show=verbose"
    Then it prints to STDERR
      """
      1 Markdown, 1 Rust, 2 TypeScript
      running 5 tasks
      """
    And it prints the lines matching
      """
      fix all \(delete empty folders\)
      delete-empty-folders(\.exe)?$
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
    And it prints the lines matching
      """
      lint all \(git diff HEAD --check\)
      ^git diff HEAD --check$
      """
    And the exit code is 0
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
      git diff HEAD --check
      git diff HEAD --color
      """

  Scenario: --scope=branch runs only the tests of the stacks changed on the branch
    When executing "trident ci --scope=branch --show=verbose"
    Then it prints to STDERR
      """
      1 TypeScript
      running 3 tasks
      """
    And it prints the lines matching
      """
      fix all \(delete empty folders\)
      delete-empty-folders(\.exe)?$
      test TypeScript \(frontend\)
      sh(\.exe)? -c 'echo running TypeScript tests'$
      running TypeScript tests
      """
    And it prints the lines matching
      """
      lint all \(git diff HEAD --check\)
      ^git diff HEAD --check$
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
      git diff HEAD --color
      git status --porcelain=v1 -z --no-renames --untracked-files=all
      git town config get-parent
      git symbolic-ref --short refs/remotes/origin/HEAD
      git rev-parse --verify --quiet refs/heads/main
      git merge-base HEAD main
      git diff -z --name-status --no-renames {SHA}...HEAD
      git diff HEAD --check
      git diff HEAD --color
      """

  Scenario: runs the tests for a stack whose last file the branch deleted
    Given I ran "git rm main.rs"
    And I ran "git commit --message=delete"
    When executing "trident ci --show=verbose"
    Then it prints to STDERR
      """
      1 Markdown, 2 TypeScript
      running 5 tasks
      """
    And it prints the lines matching
      """
      fix all \(delete empty folders\)
      delete-empty-folders(\.exe)?$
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
    And it prints the lines matching
      """
      lint all \(git diff HEAD --check\)
      ^git diff HEAD --check$
      """
    And the exit code is 0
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
      git diff HEAD --check
      git diff HEAD --color
      """

  Scenario: --scope=branch runs the tests of the stacks of deleted files
    Given I ran "git rm main.rs"
    And I ran "git commit --message=delete"
    When executing "trident ci --scope=branch --show=verbose"
    Then it prints to STDERR
      """
      1 TypeScript
      running 4 tasks
      """
    And it prints the lines matching
      """
      fix all \(delete empty folders\)
      delete-empty-folders(\.exe)?$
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
    And it prints the lines matching
      """
      lint all \(git diff HEAD --check\)
      ^git diff HEAD --check$
      """
    And it does not print
      """
      running Markdown tests
      """
    And the exit code is 0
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
      git diff HEAD --check
      git diff HEAD --color
      """

  Scenario: failing stack test
    Given I change file "trident.json" to
      """
      {
        "applications": {
          "biome": { "enabled": false },
          "rumdl": { "enabled": false }
        },
        "stacks": {
          "rust": {
            "test": [
              { "name": "failing", "command": "echo stack test failed && exit 4" }
            ]
          }
        }
      }
      """
    When executing "trident ci --show=verbose"
    Then it prints to STDERR
      """
      1 Rust
      running 3 tasks
      """
    And it prints the lines matching
      """
      fix all \(delete empty folders\)
      delete-empty-folders(\.exe)?$
      test Rust \(failing\)
      sh(\.exe)? -c 'echo stack test failed && exit 4'$
      stack test failed
      """
    And it prints the lines matching
      """
      lint all \(git diff HEAD --check\)
      ^git diff HEAD --check$
      """
    And the exit code is 4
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
      git diff HEAD --check
      """
