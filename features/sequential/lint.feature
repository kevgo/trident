Feature: run lints sequentially

  Scenario: custom lints
    Given a file "trident.json" with unix newlines
      """
      {
        "applications": {
          "biome": { "enabled": false }
        },
        "global-lint": [
          { "name": "slow", "command": "sleep 0.3 && echo slow done" },
          { "name": "fast", "command": "echo fast done" }
        ]
      }
      """
    When executing "trident lint --sequential --show=verbose"
    Then it prints to STDERR
      """
      running 2 tasks
      """
    And it prints the lines matching
      """
      lint all \(slow\)
      sh(\.exe)? -c 'sleep 0.3 && echo slow done'$
      slow done
      lint all \(fast\)
      sh(\.exe)? -c 'echo fast done'$
      fast done
      """
    And the exit code is 0
    And it runs the Git commands
      """
      git rev-parse --is-inside-work-tree
      """
