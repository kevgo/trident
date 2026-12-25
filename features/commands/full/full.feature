Feature: full runs all fixes, lints, and tests

  Scenario: runs all fixes, lints, and tests on all files
    Given a file "run-that-app" with content
      """
      biome 2.4.0
      delete-empty-folders 0.0.2
      ruff 0.15.16
      """
    And a file "trident.json" with unix newlines
      """
      {
        "global-test": [
          { "name": "unit", "command": "echo running unit tests" }
        ]
      }
      """
    And a file "main.json" with unix newlines
      """
      {  "key"  :  "value"  }
      """
    And a file "main.py" with content
      """
      print(  "hello"  )
      """
    When executing "trident full --show=verbose"
    Then it prints to STDERR
      """
      2 JSON, 1 Python
      running 7 tasks
      """
    And it prints the lines matching
      """
      fix all \(delete empty folders\)
      delete-empty-folders(\.exe)?$
      fix Python \(Ruff\)
      ruff(\.exe)? check --fix main.py$
      format Python \(Ruff\)
      ruff(\.exe)? format main.py$
      1 file reformatted
      """
    And it prints the lines matching
      """
      lint Python \(Ruff\)
      ruff(\.exe)? check main.py$
      All checks passed!
      """
    And it prints the lines matching
      """
      lint JSON \(Biome\)
      biome(\.exe)? lint main.json trident.json$
      test all \(unit\)
      sh(\.exe)? -c 'echo running unit tests'$
      running unit tests
      """
    And it prints the lines matching
      """
      fix JSON \(Biome\)
      biome(\.exe)? format --write main.json trident.json$
      """
    And the exit code is 0
    And file "main.json" now has content
      """
      { "key": "value" }
      """
    And file "main.py" now has content
      """
      print("hello")
      """
    And it runs the Git commands
      """
      git rev-parse --is-inside-work-tree
      """

  Scenario: commands.full.test runs those tests by default
    Given a file "run-that-app" with content
      """
      biome 2.4.0
      delete-empty-folders 0.0.2
      ruff 0.15.16
      """
    And a file "trident.json" with unix newlines
      """
      {
        "applications": {
          "biome": { "enabled": false }
        },
        "global-test": [
          { "name": "unit", "command": "echo running unit tests" },
          { "name": "cuke", "command": "echo running cuke tests" }
        ],
        "commands": {
          "full": {
            "test": ["unit"]
          }
        }
      }
      """
    When executing "trident full --show=verbose"
    Then it prints to STDERR
      """
      running 2 tasks
      """
    And it prints the lines matching
      """
      fix all \(delete empty folders\)
      delete-empty-folders(\.exe)?$
      test all \(unit\)
      sh(\.exe)? -c 'echo running unit tests'$
      running unit tests
      """
    And it does not print
      """
      running cuke tests
      """
    And the exit code is 0
    And it runs the Git commands
      """
      git rev-parse --is-inside-work-tree
      """
