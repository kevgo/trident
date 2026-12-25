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
    When executing "trident pitstop --show=verbose"
    Then it prints to STDERR
      """
      2 YML
      running 2 tasks
      """
    And it prints the lines matching
      """
      fix all \(delete empty folders\)
      delete-empty-folders(\.exe)?$
      fix YML \(yamlfmt\)
      yamlfmt(\.exe)? main.yml other.yml$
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
    When executing "trident pitstop --show=verbose"
    Then it prints to STDERR
      """
      1 YML
      running 2 tasks
      """
    And it prints the lines matching
      """
      fix all \(delete empty folders\)
      delete-empty-folders(\.exe)?$
      fix YML \(yamlfmt\)
      yamlfmt(\.exe)? main.yml$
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
