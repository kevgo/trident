Feature: GitHub Actions workflow files not in a Git repository

  Scenario: valid workflow
    Given a file "run-that-app" with content
      """
      actionlint 1.7.12
      delete-empty-folders 0.0.2
      """
    And a file ".github/workflows/main.yml" with unix newlines
      """
      name: CI
      on:
        push:
          branches: [main]
      jobs:
        test:
          runs-on: ubuntu-latest
          steps:
            - uses: actions/checkout@v6
      """
    When executing "trident lint --show=verbose"
    Then it prints to STDERR
      """
      1 YML
      running 1 tasks
      """
    And it prints the lines matching
      """
      lint YML \(Actionlint\)
      actionlint(\.exe)?$
      no project was found in any parent directories of ".*". check workflows directory is put correctly in your Git repository
      """
    And the exit code is 3
    And all files are unchanged
    And it runs the Git commands
      """
      git rev-parse --is-inside-work-tree
      """
