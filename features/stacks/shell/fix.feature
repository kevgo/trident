Feature: fix Shell

  Background:
    Given a file "run-that-app" with content
      """
      delete-empty-folders 0.0.2
      shellcheck 0.11.0
      shfmt 3.14.1
      """

  Scenario: valid Shell
    Given a file "one.sh" with unix newlines
      """
      #!/usr/bin/env bash
      foo() {
      \techo "one"
      }
      foo
      """
    When executing "trident fix --show=verbose"
    Then it prints to STDERR
      """
      1 Shell
      running 2 tasks
      """
    And it prints the lines matching
      """
      fix all \(delete empty folders\)
      delete-empty-folders(\.exe)?$
      fix Shell \(shfmt\)
      shfmt(\.exe)? --write one.sh$
      """
    And the exit code is 0
    And file "one.sh" is unchanged
    And it runs the Git commands
      """
      git rev-parse --is-inside-work-tree
      """

  Scenario: unformatted Shell
    Given a file "one.sh" with unix newlines
      """
      #!/usr/bin/env bash
      if [ "$1" = "a" ]
      then
            echo   "a"
      fi
      """
    And a file "two.sh" with unix newlines
      """
      #!/usr/bin/env bash
      foo()   {
      echo   "two"
      }
      foo
      """
    When executing "trident fix --show=verbose"
    Then it prints to STDERR
      """
      2 Shell
      running 2 tasks
      """
    And it prints the lines matching
      """
      fix all \(delete empty folders\)
      delete-empty-folders(\.exe)?$
      fix Shell \(shfmt\)
      shfmt(\.exe)? --write one.sh two.sh$
      """
    And the exit code is 0
    And file "one.sh" now has content
      """
      #!/usr/bin/env bash
      if [ "$1" = "a" ]; then
      \techo "a"
      fi
      """
    And file "two.sh" now has content
      """
      #!/usr/bin/env bash
      foo() {
      \techo "two"
      }
      foo
      """
    And it runs the Git commands
      """
      git rev-parse --is-inside-work-tree
      """

  Scenario: invalid Shell
    Given a file "one.sh" with unix newlines
      """
      #!/usr/bin/env bash
      if [ "$1" = "a" ]
      """
    When executing "trident fix --show=verbose"
    Then it prints to STDERR
      """
      1 Shell
      running 2 tasks
      """
    And it prints the lines matching
      """
      fix all \(delete empty folders\)
      delete-empty-folders(\.exe)?$
      fix Shell \(shfmt\)
      shfmt(\.exe)? --write one.sh$
      one.sh:2:1: `if <cond>` must be followed by `then`
      """
    And the exit code is 1
    And file "one.sh" is unchanged
    And it runs the Git commands
      """
      git rev-parse --is-inside-work-tree
      """

  Scenario: Shell with lint errors
    Given a file "one.sh" with unix newlines
      """
      #!/usr/bin/env bash
      echo $1
      """
    When executing "trident fix --show=verbose"
    Then it prints to STDERR
      """
      1 Shell
      running 2 tasks
      """
    And it prints the lines matching
      """
      fix all \(delete empty folders\)
      delete-empty-folders(\.exe)?$
      fix Shell \(shfmt\)
      shfmt(\.exe)? --write one.sh$
      """
    And the exit code is 0
    And file "one.sh" is unchanged
    And it runs the Git commands
      """
      git rev-parse --is-inside-work-tree
      """
