Feature: stack-specific tests

  Scenario: not a Git repository runs the tests of all existing stacks
    Given a file "trident.json" with content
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
    And a file "main.rs" with content
      """
      // committed Rust code on main branch
      """
    And a file "README.md" with content
      """
      # committed Markdown code on main branch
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
      """

  Scenario: global tests run together with stack tests
    Given a file "trident.json" with content
      """
      {
        "global-test": [
          { "name": "unit", "command": "echo running global tests" }
        ],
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
    And a file "main.rs" with content
      """
      // uncommitted Rust code on main branch
      """
    When executing "trident test --show=verbose"
    Then it prints to STDERR
      """
      running 2 tasks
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
    And the exit code is 0
    And it runs the Git commands
      """
      git rev-parse --is-inside-work-tree
      """

  Scenario: multiple tests for a stack
    Given a file "trident.json" with content
      """
      {
        "stacks": {
          "rust": {
            "test": [
              { "name": "one", "command": "echo first Rust test" },
              { "command": "echo unnamed Rust test" }
            ]
          }
        }
      }
      """
    And a file "main.rs" with content
      """
      // uncommitted Rust code on main branch
      """
    When executing "trident test --show=verbose"
    Then it prints to STDERR
      """
      running 2 tasks
      """
    And it prints the lines matching
      """
      test Rust \(one\)
      sh(\.exe)? -c 'echo first Rust test'$
      first Rust test
      """
    And it prints the lines matching
      """
      test Rust \(echo unnamed Rust test\)
      sh(\.exe)? -c 'echo unnamed Rust test'$
      unnamed Rust test
      """
    And the exit code is 0
    And it runs the Git commands
      """
      git rev-parse --is-inside-work-tree
      """

  Scenario: failing stack test
    Given a file "trident.json" with content
      """
      {
        "stacks": {
          "rust": {
            "test": [
              { "name": "failing", "command": "echo stack test failed && exit 4" }
            ]
          }
        }
      }
      """
    And a file "main.rs" with content
      """
      // Rust code
      """
    When executing "trident test --show=verbose"
    Then it prints to STDERR
      """
      running 1 tasks
      """
    And it prints the lines matching
      """
      test Rust \(failing\)
      sh(\.exe)? -c 'echo stack test failed && exit 4'$
      stack test failed
      """
    And the exit code is 4
    And it runs the Git commands
      """
      git rev-parse --is-inside-work-tree
      """

  Scenario: --test selects only the named global tests
    Given a file "trident.json" with content
      """
      {
        "global-test": [
          { "name": "unit", "command": "echo running global tests" }
        ],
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
    And a file "main.rs" with content
      """
      // uncommitted Rust code on main branch
      """
    When executing "trident test --test=unit --show=verbose"
    Then it prints to STDERR
      """
      running 1 tasks
      """
    And it prints the lines matching
      """
      test all \(unit\)
      sh(\.exe)? -c 'echo running global tests'$
      running global tests
      """
    And it does not print
      """
      running Rust tests
      """
    And the exit code is 0
    And it runs no Git commands

  Scenario: --test does not know stack tests
    Given a file "trident.json" with content
      """
      {
        "global-test": [
          { "name": "unit", "command": "echo running global tests" }
        ],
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
    And a file "main.rs" with content
      """
      // uncommitted Rust code on main branch
      """
    When executing "trident test --test=backend"
    Then it prints nothing to STDERR
    And it prints
      """
      unknown test: backend
      available tests: unit
      """
    And the exit code is 1
    And it runs no Git commands

  Scenario: commands.test.test selects global tests and keeps the stack tests
    Given a file "trident.json" with content
      """
      {
        "global-test": [
          { "name": "unit", "command": "echo running global unit tests" },
          { "name": "cuke", "command": "echo running global cuke tests" }
        ],
        "stacks": {
          "rust": {
            "test": [
              { "name": "backend", "command": "echo running Rust tests" }
            ]
          }
        },
        "commands": {
          "test": {
            "test": ["unit"]
          }
        }
      }
      """
    And a file "main.rs" with content
      """
      // uncommitted Rust code on main branch
      """
    When executing "trident test --show=verbose"
    Then it prints to STDERR
      """
      running 2 tasks
      """
    And it prints the lines matching
      """
      test all \(unit\)
      sh(\.exe)? -c 'echo running global unit tests'$
      running global unit tests
      """
    And it prints the lines matching
      """
      test Rust \(backend\)
      sh(\.exe)? -c 'echo running Rust tests'$
      running Rust tests
      """
    And it does not print
      """
      running global cuke tests
      """
    And the exit code is 0
    And it runs the Git commands
      """
      git rev-parse --is-inside-work-tree
      """

  Scenario: ignored files do not trigger stack tests
    Given a file "trident.json" with content
      """
      {
        "ignore-files": ["vendor/"],
        "stacks": {
          "rust": {
            "test": [
              { "name": "backend", "command": "echo running Rust tests" }
            ]
          }
        }
      }
      """
    And a file "vendor/main.rs" with content
      """
      // uncommitted Rust code on main branch
      """
    When executing "trident test --show=verbose"
    Then it prints to STDERR
      """
      running 0 tasks
      """
    And it prints nothing to STDOUT
    And it does not print
      """
      running Rust tests
      """
    And the exit code is 0
    And it runs the Git commands
      """
      git rev-parse --is-inside-work-tree
      """

  Scenario: deleting an ignored file does not trigger stack tests
    Given a Git repository
    And a committed file "trident.json" with content
      """
      {
        "ignore-files": ["vendor/"],
        "stacks": {
          "rust": {
            "test": [
              { "name": "backend", "command": "echo running Rust tests" }
            ]
          }
        }
      }
      """
    And a committed file "vendor/main.rs" with content
      """
      // committed Rust code on main branch
      """
    And I ran "git rm vendor/main.rs"
    When executing "trident test --show=verbose"
    Then it prints to STDERR
      """
      running 0 tasks
      """
    And it prints nothing to STDOUT
    And it does not print
      """
      running Rust tests
      """
    And the exit code is 0
    And it runs the Git commands
      """
      git rev-parse --is-inside-work-tree
      git status --porcelain=v1 -z --no-renames --untracked-files=all
      """
