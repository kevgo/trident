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
    When executing "trident pitstop --show=verbose"
    Then it prints to STDERR
      """
      1 CSS, 1 Python, 1 TypeScript
      running 8 tasks
      """
    And it prints the lines matching
      """
      fix all \(delete empty folders\)
      delete-empty-folders(\.exe)?$
      fix Python \(Ruff\)
      ruff(\.exe)? check --fix main.py$
      All checks passed!
      format Python \(Ruff\)
      ruff(\.exe)? format main.py$
      1 file left unchanged
      lint Python \(Ruff\)
      ruff(\.exe)? check main.py$
      All checks passed!
      """
    And it prints the lines matching
      """
      fix CSS \(Biome\)
      biome(\.exe)? format --write main.css$
      Formatted 1 file in \d+(µs|ms|s)\. Fixed 1 file\.
      lint CSS \(Biome\)
      biome(\.exe)? lint main.css$
      Checked 1 file in \d+(µs|ms|s)\. No fixes applied\.
      """
    And it prints the lines matching
      """
      fix TypeScript \(Biome\)
      biome(\.exe)? format --write main.ts$
      Formatted 1 file in \d+(µs|ms|s)\. No fixes applied\.
      lint TypeScript \(Biome\)
      biome(\.exe)? lint main.ts$
      Checked 1 file in \d+(µs|ms|s)\. No fixes applied\.
      """
    And it runs the Git commands
      """
      git rev-parse --is-inside-work-tree
      """
