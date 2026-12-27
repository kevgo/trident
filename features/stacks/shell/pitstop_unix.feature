@unix
Feature: pitstop Shell on Unix

  Background:
    Given a file "run-that-app" with content
      """
      delete-empty-folders 0.0.2
      shellcheck 0.11.0
      shfmt 3.14.1
      """

  Scenario: unformatted Shell
    Given a file "one.sh" with unix newlines
      """
      #!/usr/bin/env bash
      foo()   {
      echo   "one"
      }
      foo
      """
    When executing "trident pitstop --show=verbose"
    Then it prints to STDERR
      """
      1 Shell
      running 3 tasks
      """
    And it prints the lines matching
      """
      fix all \(delete empty folders\)
      delete-empty-folders(\.exe)?$
      fix Shell \(shfmt\)
      shfmt(\.exe)? --write one.sh$
      lint Shell \(ShellCheck\)
      shellcheck(\.exe)? one.sh$
      """
    And the exit code is 0
    And file "one.sh" now has content
      """
      #!/usr/bin/env bash
      foo() {
      \techo "one"
      }
      foo
      """
    And it runs the Git commands
      """
      git rev-parse --is-inside-work-tree
      """

  Scenario: unformatted Shell with lint errors
    Given a file "one.sh" with unix newlines
      """
      #!/usr/bin/env bash
      foo()   {
      echo   "one"
      }
      foo
      """
    And a file "two.sh" with unix newlines
      """
      #!/usr/bin/env bash
      cd   /tmp
      """
    When executing "trident pitstop --show=verbose"
    Then it prints to STDERR
      """
      2 Shell
      running 3 tasks
      """
    And it prints the lines matching
      """
      fix all \(delete empty folders\)
      delete-empty-folders(\.exe)?$
      fix Shell \(shfmt\)
      shfmt(\.exe)? --write one.sh two.sh$
      lint Shell \(ShellCheck\)
      shellcheck(\.exe)? one.sh two.sh$
      In two.sh line 2:
      cd /tmp
      \^-----\^ SC2164 \(warning\): Use 'cd ... \|\| exit' or 'cd ... \|\| return' in case cd fails.
      """
    And the exit code is 1
    And file "one.sh" now has content
      """
      #!/usr/bin/env bash
      foo() {
      \techo "one"
      }
      foo
      """
    And file "two.sh" now has content
      """
      #!/usr/bin/env bash
      cd /tmp
      """
    And it runs the Git commands
      """
      git rev-parse --is-inside-work-tree
      """
