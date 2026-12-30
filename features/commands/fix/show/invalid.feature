Feature: fix multiple stacks with invalid code

  Background:
    Given a file "run-that-app" with content
      """
      biome 2.4.0
      delete-empty-folders 0.0.2
      ruff 0.15.16
      """
    And a file "main.py" with content
      """
      print("
      """
    And a file "main.css" with unix newlines
      """
      .foo {
      """
    And a file "main.ts" with unix newlines
      """
      console.log("
      """

  Scenario: --show=output
    When executing "trident fix --show=output"
    Then it prints to STDERR
      """
      1 CSS, 1 Python, 1 TypeScript
      running 5 tasks
      """
    And it prints the lines matching
      """
      fix CSS \(Biome\)
      main.css:2:1
      """
    And it prints the lines matching
      """
      fix TypeScript \(Biome\)
      main.ts:1:13
      """
    And it runs the Git commands
      """
      git rev-parse --is-inside-work-tree
      """
    # no python error message here
    And all files are unchanged

  Scenario: --show=verbose
    When executing "trident fix --show=verbose"
    Then it prints to STDERR
      """
      1 CSS, 1 Python, 1 TypeScript
      running 5 tasks
      """
    And it prints the lines matching
      """
      fix CSS \(Biome\)
      biome(.exe)? format --write main.css$
      main.css:2:1
      """
    And it prints the lines matching
      """
      fix TypeScript \(Biome\)
      main.ts:1:13
      """
    And it runs the Git commands
      """
      git rev-parse --is-inside-work-tree
      """
    # no python error message here
    And all files are unchanged

  Scenario: --show=names
    When executing "trident fix --show=names"
    Then it prints nothing to STDERR
    And it prints the lines matching
      """
      invalid-syntax: missing closing quote in string literal
      main.py:1:7
      """
    And it prints the lines matching
      """
      fix CSS \(Biome\)
      main.css:2:1
      """
    And it prints the lines matching
      """
      fix TypeScript \(Biome\)
      main.ts:1:13
      """
    And all files are unchanged
    And it runs the Git commands
      """
      git rev-parse --is-inside-work-tree
      """

  Scenario: --show=failed
    When executing "trident fix --show=failed"
    Then it prints nothing to STDERR
    And it prints the block
      """
      invalid-syntax: missing closing quote in string literal
       --> main.py:1:7
      """
    And it prints the block
      """
      main.css:2:1
      """
    And it prints the block
      """
      main.ts:1:13
      """
    And it does not print any of these lines
      """
      fix CSS (Biome)
      fix TypeScript (Biome)
      fix Python (Ruff)
      format Python (Ruff)
      """
    And all files are unchanged
    And it runs the Git commands
      """
      git rev-parse --is-inside-work-tree
      """
