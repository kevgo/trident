Feature: "trident pitstop" runs the tests of the stacks that have changes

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
    When executing "trident pitstop --show=verbose"
    Then it prints to STDERR
      """
      1 Markdown, 1 Rust, 1 TypeScript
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
      git status --porcelain=v1 -z --no-renames --untracked-files=all
      git town config get-parent
      git symbolic-ref --short refs/remotes/origin/HEAD
      git rev-parse --verify --quiet refs/heads/main
      git merge-base HEAD main
      git diff -z --name-status --no-renames {SHA}...HEAD
      git diff HEAD --check
      """

  Scenario: on main branch, with uncommitted files
    Given a file "uncommitted.rs" with content
      """
      // uncommitted Rust change on main branch
      """
    When executing "trident pitstop --show=verbose"
    Then it prints to STDERR
      """
      1 Rust
      running 3 tasks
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
      lint all \(git diff HEAD --check\)
      ^git diff HEAD --check$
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
      git diff HEAD --check
      """

  Scenario: on feature branch, branch has commits, no uncommitted files
    Given I ran "git checkout -b feature"
    And a committed file "branch.ts" with content
      """
      // committed TypeScript change on feature branch
      """
    When executing "trident pitstop --show=verbose"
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
      git status --porcelain=v1 -z --no-renames --untracked-files=all
      git town config get-parent
      git symbolic-ref --short refs/remotes/origin/HEAD
      git rev-parse --verify --quiet refs/heads/main
      git merge-base HEAD main
      git diff -z --name-status --no-renames {SHA}...HEAD
      git diff HEAD --check
      """

  Scenario: uncommitted deletion runs the global tools and the tests of the stack of the deleted file
    Given I ran "git rm main.rs"
    When executing "trident pitstop --show=verbose"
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
      fix all \(delete empty folders\)
      delete-empty-folders(\.exe)?$
      lint all \(git diff HEAD --check\)
      ^git diff HEAD --check$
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
      git diff HEAD --check
      """

  Scenario: branch only deletes a file
    Given I ran "git checkout -b feature"
    And I ran "git rm main.rs"
    And I ran "git commit --message=delete"
    When executing "trident pitstop --show=verbose"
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
      fix all \(delete empty folders\)
      delete-empty-folders(\.exe)?$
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
      git status --porcelain=v1 -z --no-renames --untracked-files=all
      git town config get-parent
      git symbolic-ref --short refs/remotes/origin/HEAD
      git rev-parse --verify --quiet refs/heads/main
      git merge-base HEAD main
      git diff -z --name-status --no-renames {SHA}...HEAD
      git diff HEAD --check
      """

  Scenario: deleting the last file of a stack runs its tests and the global tools, but not its fixes and lints
    Given I change file "trident.json" to
      """
      {
        "applications": {
          "biome": { "enabled": false }
        },
        "global-fix": [
          { "name": "global fix", "command": "echo running global fix" }
        ],
        "global-lint": [
          { "name": "global lint", "command": "echo running global lint" }
        ],
        "global-test": [
          { "name": "unit", "command": "echo running global tests" }
        ],
        "stacks": {
          "markdown": {
            "fix": {
              "after": [
                { "name": "md fix", "command": "echo running Markdown fix" }
              ]
            }
          },
          "rust": {
            "fix": {
              "after": [
                { "name": "my fix", "command": "echo running Rust fix" }
              ]
            },
            "lint": {
              "add": [
                { "name": "my lint", "command": "echo running Rust lint" }
              ]
            },
            "test": [
              { "name": "backend", "command": "echo running Rust tests" }
            ]
          }
        },
        "commands": {
          "pitstop": {
            "test": ["unit"]
          }
        }
      }
      """
    And I ran "git add trident.json"
    And I ran "git commit --message=config"
    And I ran "git rm main.rs"
    When executing "trident pitstop --show=verbose"
    Then it prints to STDERR
      """
      running 6 tasks
      """
    And it prints the lines matching
      """
      fix all \(global fix\)
      sh(\.exe)? -c 'echo running global fix'$
      running global fix
      """
    And it prints the lines matching
      """
      lint all \(global lint\)
      sh(\.exe)? -c 'echo running global lint'$
      running global lint
      """
    And it prints the lines matching
      """
      test all \(unit\)
      sh(\.exe)? -c 'echo running global tests'$
      running global tests
      """
    And it prints the lines matching
      """
      test Rust \(backend\)
      sh(\.exe)? -c 'echo running Rust tests'$
      running Rust tests
      """
    And it prints the lines matching
      """
      fix all \(delete empty folders\)
      delete-empty-folders(\.exe)?$
      lint all \(git diff HEAD --check\)
      ^git diff HEAD --check$
      """
    And it does not print
      """
      running Rust fix
      """
    And it does not print
      """
      running Rust lint
      """
    And it does not print
      """
      running Markdown fix
      """
    And the exit code is 0
    And it runs the Git commands
      """
      git rev-parse --is-inside-work-tree
      git status --porcelain=v1 -z --no-renames --untracked-files=all
      git status --porcelain=v1 -z --no-renames --untracked-files=all
      git diff HEAD --check
      """

  Scenario: deletion together with another change runs fixes and lints
    Given I ran "git rm main.rs"
    And a file "uncommitted.ts" with content
      """
      // uncommitted TypeScript change on main branch
      """
    When executing "trident pitstop --show=verbose"
    Then it prints to STDERR
      """
      1 TypeScript
      running 4 tasks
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
      fix all \(delete empty folders\)
      delete-empty-folders(\.exe)?$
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
      git status --porcelain=v1 -z --no-renames --untracked-files=all
      git diff HEAD --check
      """

  Scenario: --scope=all runs fixes and lints despite deletion-only changes
    Given I ran "git rm main.rs"
    When executing "trident pitstop --scope=all --show=verbose"
    Then it prints to STDERR
      """
      1 Markdown, 1 TypeScript
      running 5 tasks
      """
    And it prints the block
      """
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
      fix all \(delete empty folders\)
      delete-empty-folders(\.exe)?$
      test Markdown \(text-runner\)
      sh(\.exe)? -c 'echo running Markdown tests'$
      """
    And it prints the lines matching
      """
      lint all \(git diff HEAD --check\)
      ^git diff HEAD --check$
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
      git diff HEAD --check
      """

  Scenario: --scope=uncommitted with deletion-only changes
    Given I ran "git rm main.rs"
    When executing "trident pitstop --scope=uncommitted --show=verbose"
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
      fix all \(delete empty folders\)
      delete-empty-folders(\.exe)?$
      lint all \(git diff HEAD --check\)
      ^git diff HEAD --check$
      """
    And the exit code is 0
    And it runs the Git commands
      """
      git rev-parse --is-inside-work-tree
      git status --porcelain=v1 -z --no-renames --untracked-files=all
      git diff HEAD --check
      """

  Scenario: branch deletes a file
    Given I ran "git checkout -b feature"
    And I ran "git rm main.rs"
    And I ran "git commit --message=delete"
    And a committed file "branch.ts" with content
      """
      // committed TypeScript change on feature branch
      """
    When executing "trident pitstop --show=verbose"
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
      git status --porcelain=v1 -z --no-renames --untracked-files=all
      git town config get-parent
      git symbolic-ref --short refs/remotes/origin/HEAD
      git rev-parse --verify --quiet refs/heads/main
      git merge-base HEAD main
      git diff -z --name-status --no-renames {SHA}...HEAD
      git diff HEAD --check
      """

  Scenario: --scope=all runs the tests of all stacks
    Given a file "uncommitted.rs" with content
      """
      // uncommitted Rust change on main branch
      """
    When executing "trident pitstop --scope=all --show=verbose"
    Then it prints to STDERR
      """
      1 Markdown, 2 Rust, 1 TypeScript
      running 5 tasks
      """
    And it prints the block
      """
      running Markdown tests
      """
    And it prints the block
      """
      running Rust tests
      """
    And it prints the block
      """
      running TypeScript tests
      """
    And it prints the lines matching
      """
      fix all \(delete empty folders\)
      delete-empty-folders(\.exe)?$
      test Markdown \(text-runner\)
      sh(\.exe)? -c 'echo running Markdown tests'$
      """
    And it prints the lines matching
      """
      test Rust \(backend\)
      sh(\.exe)? -c 'echo running Rust tests'$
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
      git status --porcelain=v1 -z --no-renames --untracked-files=all
      git town config get-parent
      git symbolic-ref --short refs/remotes/origin/HEAD
      git rev-parse --verify --quiet refs/heads/main
      git merge-base HEAD main
      git diff -z --name-status --no-renames {SHA}...HEAD
      git diff HEAD --check
      """

  Scenario: --test selects only the named global tests
    Given a file "uncommitted.rs" with content
      """
      // uncommitted Rust change on main branch
      """
    And I change file "trident.json" to
      """
      {
        "applications": {
          "biome": { "enabled": false }
        },
        "global-test": [
          { "name": "unit", "command": "echo running global tests" }
        ],
        "stacks": {
          "rust": {
            "test": [
              { "name": "backend", "command": "echo running Rust tests" }
            ]
          }
        }
      }
      """
    When executing "trident pitstop --test=unit --show=verbose"
    Then it prints to STDERR
      """
      running 3 tasks
      """
    And it prints the lines matching
      """
      fix all \(delete empty folders\)
      delete-empty-folders(\.exe)?$
      test all \(unit\)
      sh(\.exe)? -c 'echo running global tests'$
      running global tests
      """
    And it prints the lines matching
      """
      lint all \(git diff HEAD --check\)
      ^git diff HEAD --check$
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
      git diff HEAD --check
      """

  Scenario: failing stack test
    Given a file "uncommitted.rs" with content
      """
      // uncommitted Rust change on main branch
      """
    And I change file "trident.json" to
      """
      {
        "applications": {
          "biome": { "enabled": false }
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
    When executing "trident pitstop --show=verbose"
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
      git status --porcelain=v1 -z --no-renames --untracked-files=all
      git diff HEAD --check
      """

  Scenario: stack tests do not run when a lint fails
    Given a file "uncommitted.rs" with content
      """
      // uncommitted Rust change on main branch
      """
    And I change file "trident.json" to
      """
      {
        "applications": {
          "biome": { "enabled": false }
        },
        "stacks": {
          "rust": {
            "lint": {
              "add": [
                { "name": "failing", "command": "exit 3" }
              ]
            },
            "test": [
              { "name": "backend", "command": "echo running Rust tests" }
            ]
          }
        }
      }
      """
    When executing "trident pitstop --show=verbose"
    Then it prints to STDERR
      """
      1 Rust
      running 4 tasks
      """
    And it prints the lines matching
      """
      fix all \(delete empty folders\)
      delete-empty-folders(\.exe)?$
      lint Rust \(failing\)
      sh(\.exe)? -c 'exit 3'$
      """
    And it does not print
      """
      running Rust tests
      """
    And the exit code is 3
    And it runs the Git commands
      """
      git rev-parse --is-inside-work-tree
      git status --porcelain=v1 -z --no-renames --untracked-files=all
      """

  @unix
  Scenario: stack tests run after the fixes of all stacks
    Given a file "uncommitted.rs" with content
      """
      // uncommitted Rust change on main branch
      """
    And a file "uncommitted.toml" with content
      """
      key = "value"
      """
    And I change file "trident.json" to
      """
      {
        "applications": {
          "biome": { "enabled": false },
          "taplo": { "enabled": false }
        },
        "stacks": {
          "rust": {
            "test": [
              { "name": "backend", "command": "cat marker.txt" }
            ]
          },
          "toml": {
            "fix": {
              "replace": [
                { "name": "slow fix", "command": "sleep 1 && echo written-by-fix > marker.txt" }
              ]
            }
          }
        }
      }
      """
    When executing "trident pitstop --show=verbose"
    Then it prints to STDERR
      """
      1 Rust, 1 TOML
      running 4 tasks
      """
    And it prints the lines matching
      """
      fix all \(delete empty folders\)
      delete-empty-folders(\.exe)?$
      fix TOML \(slow fix\)
      sh(\.exe)? -c 'sleep 1 && echo written-by-fix > marker.txt'$
      test Rust \(backend\)
      sh(\.exe)? -c 'cat marker.txt'$
      written-by-fix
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
      git status --porcelain=v1 -z --no-renames --untracked-files=all
      git diff HEAD --check
      """
