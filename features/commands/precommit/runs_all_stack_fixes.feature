Feature: "trident precommit" runs all fixes for the changed files

  Scenario: runs Tikibase even though its config file is not changed
    Given a Git repository
    And a file "run-that-app" with content
      """
      delete-empty-folders 0.0.2
      rumdl 0.2.14
      tikibase 0.6.2
      """
    And a file "tikibase.json" with unix newlines
      """
      {
        "ignore": [
          "run-that-app"
        ],
        "bidiLinks": false
      }
      """
    And a file "one.md" with content
      """
      # One

      text
      """
    And I ran "git add -A"
    And I ran "git commit -m original"
    And I change file "one.md" to
      """
      # New   one

      text
      """
    And I ran "git add one.md"
    When executing "trident precommit --show=verbose"
    Then it prints to STDERR
      """
      1 Markdown
      running 3 tasks
      """
    And it prints the lines matching
      """
      fix all \(delete empty folders\)
      delete-empty-folders(\.exe)?$
      fix Markdown \(tikibase\)
      tikibase(\.exe)? fix$
      fix Markdown \(rumdl\)
      rumdl(\.exe)? fmt one.md$
      one.md:1:6: \[MD064\] Multiple consecutive spaces \(3\) found \[fixed\]
      """
    And the exit code is 0
    And file "one.md" now has content
      """
      # New one

      text
      """
    And the staged changes are
      """
      diff --git a/one.md b/one.md
      index b3e70d0..4168e2b 100644
      --- a/one.md
      +++ b/one.md
      @@ -1,3 +1,3 @@
      -# One
      +# New one
       text
      """
    And there are no unstaged changes
    And it runs the Git commands
      """
      git rev-parse --is-inside-work-tree
      git status --porcelain=v1 -z --no-renames
      git add -- one.md
      """
