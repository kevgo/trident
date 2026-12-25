@windows
Feature: lint Shell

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
      echo "one"
      """
    When executing "trident lint --show=verbose"
    Then it prints to STDERR
      """
      running 0 tasks
      """
    And it prints nothing to STDOUT
    And the exit code is 0
    And all files are unchanged
    And it runs the Git commands
      """
      git rev-parse --is-inside-work-tree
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
    When executing "trident lint --show=verbose"
    Then it prints to STDERR
      """
      running 0 tasks
      """
    And it prints nothing to STDOUT
    And the exit code is 0
    And all files are unchanged
    And it runs the Git commands
      """
      git rev-parse --is-inside-work-tree
      """

  Scenario: invalid Shell
    Given a file "one.sh" with unix newlines
      """
      #!/usr/bin/env bash
      echo $1
      """
    When executing "trident lint --show=verbose"
    Then it prints to STDERR
      """
      running 0 tasks
      """
    And it prints nothing to STDOUT
    And the exit code is 0
    And all files are unchanged
    And it runs the Git commands
      """
      git rev-parse --is-inside-work-tree
      """
