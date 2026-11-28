Feature: run lints sequentially

  Scenario: custom lints
    Given a file "trident.json" with unix newlines
      """
      {
        "applications": {
          "biome": { "enabled": false }
        },
        "global-lints": [
          { "name": "slow", "command": "sleep 0.3 && echo slow done" },
          { "name": "fast", "command": "echo fast done" }
        ]
      }
      """
    When executing "trident lint --sequential --show=output"
    Then it prints to STDERR
      """
      running 2 tasks
      """
    And it prints
      """
      lint all (slow)
      slow done
      lint all (fast)
      fast done
      """
    And the exit code is 0
    And it runs the Git commands
      """
      git rev-parse --is-inside-work-tree
      """
