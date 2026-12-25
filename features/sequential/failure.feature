Feature: sequential runs continue after a failure

  Scenario: the first test fails
    Given a file "trident.json" with unix newlines
      """
      {
        "global-test": [
          { "name": "one", "command": "echo one failed && exit 3" },
          { "name": "two", "command": "echo two done" },
          { "name": "three", "command": "echo three failed && exit 4" }
        ]
      }
      """
    When executing "trident test --sequential --show=verbose"
    Then it prints to STDERR
      """
      running 3 tasks
      """
    And it prints the lines matching
      """
      test all \(one\)
      sh(\.exe)? -c 'echo one failed && exit 3'$
      one failed
      test all \(two\)
      sh(\.exe)? -c 'echo two done'$
      two done
      test all \(three\)
      sh(\.exe)? -c 'echo three failed && exit 4'$
      three failed
      """
    And the exit code is 4
    And it runs no Git commands
