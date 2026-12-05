Feature: "trident ci" also fixes and lints the files that the "before" fixes create

  Scenario: a "before" fix creates a file
    Given a Git repository
    And a committed file "run-that-app" with content
      """
      biome 2.4.0
      delete-empty-folders 0.0.2
      rumdl 0.2.14
      """
    And a committed file "trident.json" with content
      """
      {
        "stacks": {
          "json": {
            "fix": {
              "replace": []
            }
          },
          "markdown": {
            "fix": {
              "before": [
                {
                  "name": "generate",
                  "command": "cp template.txt generated.md"
                }
              ]
            }
          }
        }
      }
      """
    And a committed file "template.txt" with content
      """
      #     Generated
      """
    And a committed file "readme.md" with content
      """
      # Readme
      """
    When executing "trident ci --show=verbose"
    Then it prints to STDERR
      """
      1 JSON, 1 Markdown
      running 6 tasks
      """
    And it prints the lines matching
      """
      fix Markdown \(generate\)
      rumdl fmt generated.md readme.md$
      rumdl check generated.md readme.md$
      """
    And the exit code is 0
    And file "generated.md" now has content
      """
      # Generated
      """
    And file "readme.md" is unchanged
    And it runs the Git commands
      """
      git rev-parse --is-inside-work-tree
      git diff HEAD --color
      git diff HEAD --check
      git diff HEAD --color
      """
