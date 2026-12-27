Feature: run a pitstop sequentially

  Scenario: custom fixes, lints, and tests
    Given a file "trident.json" with unix newlines
      """
      {
        "applications": {
          "delete-empty-folders": { "enabled": false },
          "biome": { "enabled": false }
        },
        "global-fix": [
          { "name": "my fix", "command": "echo my fix done" }
        ],
        "global-lint": [
          { "name": "slow lint", "command": "sleep 0.3 && echo slow lint done" },
          { "name": "fast lint", "command": "echo fast lint done" }
        ],
        "global-test": [
          { "name": "unit", "command": "echo unit done" }
        ]
      }
      """
    When executing "trident pitstop --sequential --test=unit --show=verbose"
    Then it prints to STDERR
      """
      running 4 tasks
      """
    And it prints the lines matching
      """
      fix all \(my fix\)
      sh(\.exe)? -c 'echo my fix done'$
      my fix done
      lint all \(slow lint\)
      sh(\.exe)? -c 'sleep 0.3 && echo slow lint done'$
      slow lint done
      lint all \(fast lint\)
      sh(\.exe)? -c 'echo fast lint done'$
      fast lint done
      test all \(unit\)
      sh(\.exe)? -c 'echo unit done'$
      unit done
      """
    And the exit code is 0
    And it runs the Git commands
      """
      git rev-parse --is-inside-work-tree
      """
