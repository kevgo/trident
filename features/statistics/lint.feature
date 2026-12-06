Feature: display statistics about the codebase

  Scenario: multiple stacks
    Given a file "run-that-app" with content
      """
      biome 2.4.0
      ruff 0.15.16
      """
    And a file "main.py" with content
      """
      print("Hello, world!")
      """
    And a file "main.css" with unix newlines
      """
      p {
      \tcolor: red;
      }
      """
    And a file "main.ts" with unix newlines
      """
      console.log("hello");
      """
    When executing "trident lint --show=verbose"
    Then it prints to STDERR
      """
      1 CSS, 1 Python, 1 TypeScript
      running 3 tasks
      """
    And it prints the lines matching
      """
      lint Python \(Ruff\)
      ruff(\.exe)? check main.py$
      All checks passed!
      """
    And it prints the lines matching
      """
      lint TypeScript \(Biome\)
      biome(\.exe)? lint main.ts$
      Checked 1 file in \d+(µs|ms|s)\. No fixes applied\.
      """
    And it prints the lines matching
      """
      lint CSS \(Biome\)
      biome(\.exe)? lint main.css$
      Checked 1 file in \d+(µs|ms|s)\. No fixes applied\.
      """
    And it runs the Git commands
      """
      git rev-parse --is-inside-work-tree
      """
