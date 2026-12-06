Feature: pitstop SQL

  Background:
    Given a file "run-that-app" with content
      """
      biome 2.4.0
      sqlfmt 0.32.0
      uv 0.13.0
      """
    And a file "trident.json" with unix newlines
      """
      {
        "applications": {
          "delete_empty_folders": {
            "enabled": false
          },
          "git_diff_check": {
            "enabled": false
          },
          "biome": {
            "enabled": false
          },
          "rumdl": {
            "enabled": false
          },
          "ruff": {
            "enabled": false
          },
          "taplo": {
            "enabled": false
          }
        }
      }
      """

  Scenario: unformatted SQL
    Given a file "one.sql" with content
      """
      SELECT            id, name FROM one
      """
    And a file "two.sql" with content
      """
      SELECT            id, name FROM two
      """
    When executing "trident pitstop --show=verbose"
    Then it prints to STDERR
      """
      2 SQL
      running 1 tasks
      """
    And it prints the lines matching
      """
      fix SQL \(sqlfmt\)
      sqlfmt(\.exe)? one.sql two.sql$
      2 files formatted.
      0 files left unchanged.
      one.sql formatted.
      two.sql formatted.
      """
    And the exit code is 0
    And file "one.sql" now has content
      """
      select id, name from one
      """
    And file "two.sql" now has content
      """
      select id, name from two
      """
    And it runs the Git commands
      """
      git rev-parse --is-inside-work-tree
      """

  Scenario: unformatted SQL with lint errors
    Given a file "one.sql" with content
      """
      SELECT INTO
      """
    When executing "trident pitstop --show=verbose"
    Then it prints to STDERR
      """
      1 SQL
      running 1 tasks
      """
    And it prints the lines matching
      """
      fix SQL \(sqlfmt\)
      sqlfmt(\.exe)? one.sql$
      1 file left unchanged.
      """
    And the exit code is 0
    And file "one.sql" is unchanged
    And it runs the Git commands
      """
      git rev-parse --is-inside-work-tree
      """
