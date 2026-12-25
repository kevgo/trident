Feature: "trident pitstop" also fixes and lints the files that the "before" fixes change

  Scenario: a "before" fix changes a file outside of the scope
    Given a Git repository
    And a committed file "run-that-app" with content
      """
      delete-empty-folders 0.0.2
      rumdl 0.2.14
      """
    And a committed file "trident.json" with content
      """
      {
        "stacks": {
          "markdown": {
            "fix": {
              "before": [
                { "name": "generate", "command": "cp template.md generated.md" }
              ]
            }
          }
        }
      }
      """
    And a committed file "template.md" with content
      """
      #     New
      """
    And a committed file "generated.md" with content
      """
      # Old
      """
    And I ran "git checkout -b feature"
    And a committed file "on-branch.md" with content
      """
      #     Branch
      """
    When executing "trident pitstop --show=verbose"
    Then it prints to STDERR
      """
      1 Markdown
      running 5 tasks
      """
    And it prints the lines matching
      """
      fix Markdown \(generate\)
      rumdl fmt generated.md on-branch.md$
      rumdl check generated.md on-branch.md$
      """
    And the exit code is 0
    And file "generated.md" now has content
      """
      # New
      """
    And file "on-branch.md" now has content
      """
      # Branch
      """
    And it runs the Git commands
      """
      git rev-parse --is-inside-work-tree
      git status --porcelain=v1 -z --no-renames --untracked-files=all
      git town config get-parent
      git symbolic-ref --short refs/remotes/origin/HEAD
      git rev-parse --verify --quiet refs/heads/main
      git merge-base HEAD main
      git diff -z --name-status --no-renames {SHA}...HEAD
      git status --porcelain=v1 -z --no-renames --untracked-files=all
      git diff HEAD --check
      """
