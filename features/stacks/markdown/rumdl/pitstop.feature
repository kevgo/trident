Feature: pitstop Markdown

  Background:
    Given a file "run-that-app" with content
      """
      delete-empty-folders 0.0.2
      rumdl 0.2.14
      """

  Scenario: unformatted Markdown
    Given a file "main.md" with content
      """
      #     Hello
      """
    When executing "trident pitstop --show=verbose"
    Then it prints to STDERR
      """
      1 Markdown
      running 3 tasks
      """
    And it prints the lines matching
      """
      fix all \(delete empty folders\)
      delete-empty-folders(\.exe)?$
      fix Markdown \(rumdl\)
      rumdl(\.exe)? fmt main.md$
      main.md:1:2: \[MD019\] Multiple spaces \(5\) after # in heading \[fixed\]
      lint Markdown \(rumdl\)
      rumdl(\.exe)? check main.md$
      """
    And the exit code is 0
    And file "main.md" now has content
      """
      # Hello
      """
    And it runs the Git commands
      """
      git rev-parse --is-inside-work-tree
      """

  Scenario: file with spaces in the name
    Given a file "my file.md" with content
      """
      #     Hello
      """
    When executing "trident pitstop --show=verbose"
    Then it prints to STDERR
      """
      1 Markdown
      running 3 tasks
      """
    And it prints the lines matching
      """
      fix all \(delete empty folders\)
      delete-empty-folders(\.exe)?$
      fix Markdown \(rumdl\)
      rumdl(\.exe)? fmt 'my file.md'$
      my file.md:1:2: \[MD019\] Multiple spaces \(5\) after # in heading \[fixed\]
      lint Markdown \(rumdl\)
      rumdl(\.exe)? check 'my file.md'$
      """
    And the exit code is 0
    And file "my file.md" now has content
      """
      # Hello
      """
    And it runs the Git commands
      """
      git rev-parse --is-inside-work-tree
      """

  Scenario: unformatted Markdown with lint errors
    Given a file "main.md" with content
      """
      one



      two
      """
    When executing "trident pitstop --show=verbose"
    Then it prints to STDERR
      """
      1 Markdown
      running 3 tasks
      """
    And it prints the lines matching
      """
      fix all \(delete empty folders\)
      delete-empty-folders(\.exe)?$
      fix Markdown \(rumdl\)
      rumdl(\.exe)? fmt main.md$
      main.md:1:1: \[MD041\] First line in file should be a level 1 heading
      lint Markdown \(rumdl\)
      rumdl(\.exe)? check main.md$
      main.md:1:1: \[MD041\] First line in file should be a level 1 heading
      """
    And the exit code is 1
    And file "main.md" now has content
      """
      one

      two
      """
    And it runs the Git commands
      """
      git rev-parse --is-inside-work-tree
      """
