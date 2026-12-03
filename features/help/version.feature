Feature: Displaying the version

  Scenario Outline: help command
    When executing "trident <ARG>"
    Then it prints nothing to STDERR
    And it prints
      """
      trident 0.2.0
      """
    And the exit code is 0
    And it runs no Git commands

    Examples:
      | ARG       |
      | --version |
      | -V        |
