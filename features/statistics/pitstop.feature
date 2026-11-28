Feature: display statistics about the codebase during pitstop

  Scenario: multiple stacks
    Given a file "run-that-app" with content
      """
      biome 2.4.0
      delete-empty-folders 0.0.2
      ruff 0.15.16
      """
    And a file "main.py" with content
      """
      print("Hello, world!")
      """
    And a file "main.css" with unix newlines
      """
      p {
        color: red;
      }
      """
    And a file "main.ts" with unix newlines
      """
      console.log("hello");
      """
    When executing "trident pitstop --show=output"
    Then it prints to STDERR
      """
      1 CSS, 1 Python, 1 TypeScript
      running 8 tasks
      """
    And it prints only these regexes in any order
      """
      fix all \(delete empty folders\)
      fix Python \(Ruff\)
      All checks passed!
      fix TypeScript \(Biome\)
      Formatted 1 file in \d+(µs|ms|s)\. No fixes applied\.
      fix CSS \(Biome\)
      Formatted 1 file in \d+(µs|ms|s)\. Fixed 1 file\.
      format Python \(Ruff\)
      1 file left unchanged
      lint Python \(Ruff\)
      All checks passed!
      lint TypeScript \(Biome\)
      Checked 1 file in \d+(µs|ms|s)\. No fixes applied\.
      lint CSS \(Biome\)
      Checked 1 file in \d+(µs|ms|s)\. No fixes applied\.
      """
    And it runs the Git commands
      """
      git rev-parse --is-inside-work-tree
      """
