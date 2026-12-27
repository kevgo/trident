Feature: how the "postedit" command handles stack tests

  Scenario: does not run stack tests
    Given a Git repository
    And a committed file "run-that-app" with content
      """
      delete-empty-folders 0.0.2
      """
    And a committed file "trident.json" with content
      """
      {
        "stacks": {
          "rust": {
            "test": [
              { "name": "backend", "command": "echo running Rust tests" }
            ]
          }
        }
      }
      """
    And a file "main.rs" with content
      """
      // uncommitted Rust code on main branch
      """
    When executing "trident postedit --show=verbose"
    Then it prints to STDERR
      """
      running 1 tasks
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
