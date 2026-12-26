Feature: lint Dockerfile

  Background:
    Given a file "run-that-app" with content
      """
      delete-empty-folders 0.0.2
      hadolint 2.15.1
      """

  Scenario: valid Dockerfile
    Given a file "Dockerfile" with content
      """
      FROM alpine:3.20
      USER 65534
      """
    When executing "trident lint --show=verbose"
    Then it prints to STDERR
      """
      1 Dockerfile
      running 1 tasks
      """
    And it prints the lines matching
      """
      lint Dockerfile \(hadolint\)
      hadolint(\.exe)? Dockerfile$
      """
    And the exit code is 0
    And file "Dockerfile" is unchanged
    And it runs the Git commands
      """
      git rev-parse --is-inside-work-tree
      """

  Scenario: invalid Dockerfile
    Given a file "Dockerfile" with content
      """
      FROM alpine:3.20
      WORKDIR tmp
      """
    And a file "subdir/Dockerfile" with content
      """
      FROM alpine:3.20

      WORKDIR other
      """
    When executing "trident lint --show=verbose"
    Then it prints to STDERR
      """
      2 Dockerfile
      running 1 tasks
      """
    And it prints the lines matching
      """
      lint Dockerfile \(hadolint\)
      hadolint(\.exe)? Dockerfile "?subdir[/\\]+Dockerfile"?$
      Dockerfile:2 DL3000 error: Use absolute WORKDIR
      subdir[/\\]Dockerfile:3 DL3000 error: Use absolute WORKDIR
      """
    And the exit code is 1
    And file "Dockerfile" is unchanged
    And file "subdir/Dockerfile" is unchanged
    And it runs the Git commands
      """
      git rev-parse --is-inside-work-tree
      """
