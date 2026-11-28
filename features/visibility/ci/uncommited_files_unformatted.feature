Feature: CI doesn't care about uncommitted files that are unformatted

  Background:
    Given a Git repository
    And a file "run-that-app" with content
      """
      biome 2.4.0
      delete-empty-folders 0.0.2
      ruff 0.15.16
      """
    And a file "main.py" with content
      """
      print(  "hello"  )
      """
    And a file "main.css" with unix newlines
      """
      p {
        color : red ;
      }
      """
    And a file "main.ts" with unix newlines
      """
      console.log(  "hello"  );
      """

  Scenario: --show=output
    When executing "trident ci --show=output"
    Then it prints to STDERR
      """
      1 CSS, 1 Python, 1 TypeScript
      running 9 tasks
      """
    And it prints the block
      """
      delete empty folders
      """
    And it prints the block
      """
      fix TypeScript (Biome)
      """
    And it prints the block
      """
      fix CSS (Biome)
      """
    And it prints the block
      """
      fix Python (Ruff)
      All checks passed!
      """
    And it prints the block
      """
      format Python (Ruff)
      1 file reformatted
      """
    And it prints the block
      """
      lint Python (Ruff)
      """
    And it prints the block
      """
      lint TypeScript (Biome)
      """
    And it prints the block
      """
      lint CSS (Biome)
      """
    And the exit code is 0
    And file "main.css" now has content
      """
      p {
      \tcolor: red;
      }
      """
    And file "main.py" now has content
      """
      print("hello")
      """
    And file "main.ts" now has content
      """
      console.log("hello");
      """
    And it runs the Git commands
      """
      git rev-parse --is-inside-work-tree
      git diff HEAD --color
      git diff HEAD --check
      git diff HEAD --color
      """

  Scenario: --show=verbose
    When executing "trident ci --show=verbose"
    Then it prints to STDERR
      """
      1 CSS, 1 Python, 1 TypeScript
      running 9 tasks
      """
    And it prints the lines matching
      """
      delete empty folders
      delete-empty-folders
      """
    And it prints the lines matching
      """
      fix TypeScript \(Biome\)
      biome(.exe)? format --write main.ts
      """
    And it prints the lines matching
      """
      fix CSS \(Biome\)
      biome(.exe)? format --write main.css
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
      1 file reformatted
      """
    And it prints the lines matching
      """
      lint Python \(Ruff\)
      ruff(.exe)? check main.py
      """
    And it prints the lines matching
      """
      lint TypeScript \(Biome\)
      biome(.exe)? lint main.ts
      """
    And it prints the lines matching
      """
      lint CSS \(Biome\)
      biome(.exe)? lint main.css
      """
    And the exit code is 0
    And file "main.css" now has content
      """
      p {
      \tcolor: red;
      }
      """
    And file "main.py" now has content
      """
      print("hello")
      """
    And file "main.ts" now has content
      """
      console.log("hello");
      """
    And it runs the Git commands
      """
      git rev-parse --is-inside-work-tree
      git diff HEAD --color
      git diff HEAD --check
      git diff HEAD --color
      """

  Scenario: --show=names
    When executing "trident ci --show=names"
    Then it prints nothing to STDERR
    And it prints only these lines in any order
      """
      fix all (delete empty folders)
      fix Python (Ruff)
      format Python (Ruff)
      fix TypeScript (Biome)
      fix CSS (Biome)
      lint Python (Ruff)
      lint TypeScript (Biome)
      lint CSS (Biome)
      lint all (git diff HEAD --check)
      """
    And it does not print a block matching
      """
      running .* task
      """
    And the exit code is 0
    And file "main.css" now has content
      """
      p {
      \tcolor: red;
      }
      """
    And file "main.py" now has content
      """
      print("hello")
      """
    And file "main.ts" now has content
      """
      console.log("hello");
      """
    And it runs the Git commands
      """
      git rev-parse --is-inside-work-tree
      git diff HEAD --color
      git diff HEAD --check
      git diff HEAD --color
      """

  Scenario: --show=failed
    When executing "trident ci --show=failed"
    Then it prints nothing to STDERR
    And it prints nothing to STDOUT
    And the exit code is 0
    And file "main.css" now has content
      """
      p {
      \tcolor: red;
      }
      """
    And file "main.py" now has content
      """
      print("hello")
      """
    And file "main.ts" now has content
      """
      console.log("hello");
      """
    And it runs the Git commands
      """
      git rev-parse --is-inside-work-tree
      git diff HEAD --color
      git diff HEAD --check
      git diff HEAD --color
      """
