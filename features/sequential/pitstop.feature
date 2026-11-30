Feature: run a pitstop sequentially

  Scenario: custom fixes, lints, and tests
    Given a file "trident.json" with unix newlines
      """
      {
        "applications": {
          "delete-empty-folders": { "enabled": false },
          "biome": { "enabled": false }
        },
        "global-fixes": [
          { "name": "my fix", "command": "echo my fix done" }
        ],
        "global-lints": [
          { "name": "slow lint", "command": "sleep 0.3 && echo slow lint done" },
          { "name": "fast lint", "command": "echo fast lint done" }
        ],
        "global-tests": [
          { "name": "unit", "command": "echo unit done" }
        ]
      }
      """
    When executing "trident pitstop --sequential --test=unit --show=output"
    Then it prints to STDERR
      """
      running 4 tasks
      """
    And it prints
      """
      fix all (my fix)
      my fix done
      lint all (slow lint)
      slow lint done
      lint all (fast lint)
      fast lint done
      test all (unit)
      unit done
      """
    And the exit code is 0
    And it runs the Git commands
      """
      git rev-parse --is-inside-work-tree
      """
