Feature: CI multiple formatted stacks

  Background:
    Given a file "run-that-app" with content
      """
      biome 2.4.0
      delete-empty-folders 0.0.2
      ruff 0.15.16
      """
    And a file "main.py" with content
      """
      print("hello")
      """
    And a file "main.css" with unix newlines
      """
      .foo {
      \tcolor: red;
      }
      """
    And a file "main.ts" with unix newlines
      """
      console.log("hello");
      """

  Scenario: --show=output
    When executing "trident ci --show=output"
    Then it prints to STDERR
      """
      1 CSS, 1 Python, 1 TypeScript
      running 8 tasks
      """
    And it prints the block
      """
      fix Python (Ruff)
      All checks passed!
      """
    And it prints the block
      """
      format Python (Ruff)
      1 file left unchanged
      """
    And it prints the block
      """
      lint Python (Ruff)
      All checks passed!
      """
    And it prints the lines
      """
      fix CSS (Biome)
      """
    And it prints the lines
      """
      lint CSS (Biome)
      """
    And it prints the lines
      """
      fix TypeScript (Biome)
      """
    And it prints the lines
      """
      lint TypeScript (Biome)
      """
    And the exit code is 0
    And all files are unchanged
    And it runs the Git commands
      """
      git rev-parse --is-inside-work-tree
      """

  Scenario: --show=verbose
    When executing "trident ci --show=verbose"
    Then it prints to STDERR
      """
      1 CSS, 1 Python, 1 TypeScript
      running 8 tasks
      """
    And it prints the lines
      """
      fix CSS (Biome)
      """
    And it prints the lines
      """
      lint CSS (Biome)
      """
    And it prints the lines
      """
      fix TypeScript (Biome)
      """
    And it prints the lines
      """
      lint TypeScript (Biome)
      """
    And it prints the lines matching
      """
      fix Python \(Ruff\)
      ruff(.exe)? check --fix main.py
      All checks passed!
      """
    And it prints the lines matching
      """
      format Python \(Ruff\)
      ruff(.exe)? format main.py
      1 file left unchanged
      """
    And it prints the lines matching
      """
      lint Python \(Ruff\)
      ruff(.exe)? check main.py
      All checks passed!
      """
    And the exit code is 0
    And all files are unchanged
    And it runs the Git commands
      """
      git rev-parse --is-inside-work-tree
      """

  Scenario: --show=names
    When executing "trident ci --show=names"
    Then it prints nothing to STDERR
    And it prints only these lines in any order
      """
      fix all (delete empty folders)
      fix Python (Ruff)
      format Python (Ruff)
      lint Python (Ruff)
      fix CSS (Biome)
      lint CSS (Biome)
      fix TypeScript (Biome)
      lint TypeScript (Biome)
      """
    And the exit code is 0
    And all files are unchanged
    And it runs the Git commands
      """
      git rev-parse --is-inside-work-tree
      """

  Scenario: --show=failed
    When executing "trident ci --show=failed"
    Then it prints nothing to STDERR
    And it prints nothing to STDOUT
    And the exit code is 0
    And all files are unchanged
    And it runs the Git commands
      """
      git rev-parse --is-inside-work-tree
      """
