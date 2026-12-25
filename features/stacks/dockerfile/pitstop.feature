Feature: pitstop Dockerfile with hadolint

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
    When executing "trident pitstop --show=verbose"
    Then it prints to STDERR
      """
      1 Dockerfile
      running 2 tasks
      """
    And it prints the lines matching
      """
      fix all \(delete empty folders\)
      delete-empty-folders(\.exe)?$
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
    When executing "trident pitstop --show=verbose"
    Then it prints to STDERR
      """
      1 Dockerfile
      running 2 tasks
      """
    And it prints the lines matching
      """
      fix all \(delete empty folders\)
      delete-empty-folders(\.exe)?$
      lint Dockerfile \(hadolint\)
      hadolint(\.exe)? Dockerfile$
      Dockerfile:2 DL3000 error: Use absolute WORKDIR
      """
    And the exit code is 1
    And file "Dockerfile" is unchanged
    And it runs the Git commands
      """
      git rev-parse --is-inside-work-tree
      """
