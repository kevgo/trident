Feature: pitstop YML

  Scenario: unformatted YML
    Given a file "run-that-app" with content
      """
      delete-empty-folders 0.0.2
      yamlfmt 0.21.0
      """
    And a file "main.yml" with unix newlines
      """
      key:     value
      """
    And a file "other.yml" with unix newlines
      """
      key:     other
      """
    When executing "trident pitstop --show=output"
    Then it prints to STDERR
      """
      2 YML
      running 2 tasks
      """
    And it prints the lines
      """
      fix YML (yamlfmt)
      """
    And the exit code is 0
    And file "main.yml" now has content
      """
      key: value
      """
    And file "other.yml" now has content
      """
      key: other
      """
    And it runs the Git commands
      """
      git rev-parse --is-inside-work-tree
      """

  Scenario: duplicate keys
    Given a file "run-that-app" with content
      """
      delete-empty-folders 0.0.2
      yamlfmt 0.21.0
      """
    And a file "main.yml" with unix newlines
      """
      key:     value
      key:     other
      """
    When executing "trident pitstop --show=output"
    Then it prints to STDERR
      """
      1 YML
      running 2 tasks
      """
    And it prints the lines
      """
      fix YML (yamlfmt)
      """
    And the exit code is 0
    And file "main.yml" now has content
      """
      key: value
      key: other
      """
    And it runs the Git commands
      """
      git rev-parse --is-inside-work-tree
      """
