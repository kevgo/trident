Feature: "trident pitstop" skips disabled applications

  Background:
    Given a file "run-that-app" with content
      """
      biome 2.4.0
      delete-empty-folders 0.0.2
      taplo 0.10.0
      """
    And a file "config.toml" with unix newlines
      """
      key =     "value"
      """

  Scenario: skips a disabled application
    Given a file "trident.json" with unix newlines
      """
      {
        "applications": {
          "taplo": {
            "enabled": false
          }
        }
      }
      """
    When executing "trident pitstop --show=output"
    Then it prints to STDERR
      """
      1 JSON
      running 3 tasks
      """
    And it prints the block
      """
      delete empty folders
      """
    And it does not print
      """
      Taplo
      """
    And the exit code is 0
    And file "config.toml" is unchanged
    And it runs the Git commands
      """
      git rev-parse --is-inside-work-tree
      """

  Scenario: skips a disabled global application
    Given a file "trident.json" with unix newlines
      """
      {
        "applications": {
          "delete_empty_folders": {
            "enabled": false
          }
        }
      }
      """
    When executing "trident pitstop --show=output"
    Then it prints to STDERR
      """
      1 JSON, 1 TOML
      running 4 tasks
      """
    And it prints the block
      """
      Taplo
      """
    And it does not print
      """
      delete empty folders
      """
    And the exit code is 0
    And file "config.toml" now has content
      """
      key = "value"
      """
    And it runs the Git commands
      """
      git rev-parse --is-inside-work-tree
      """
