Feature: wrong CLI command

  Scenario: calling a non-existing subcommand
    When executing "trident zonk"
    Then it prints nothing to STDERR
    And it prints the lines matching
      """
      error: unrecognized subcommand 'zonk'

      Usage: trident(.exe)? <COMMAND>

      For more information, try '--help'.
      """
    And the exit code is 1
    And it runs no Git commands
