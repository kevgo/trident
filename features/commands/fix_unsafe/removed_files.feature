Feature: "trident fix-unsafe" correctly handles deleted files

  Background:
    Given a Git repository
    And a committed file "run-that-app" with content
      """
      ruff 0.15.16
      """
    And a committed file "trident.json" with content
      """
      {
        "applications": {
          "biome": { "enabled": false },
          "delete-empty-folders": { "enabled": false },
          "git-diff-check": { "enabled": false }
        }
      }
      """
    And a committed file ".ruff.toml" with content
      """
      [lint]
      extend-select = ["B006"]
      """
    And a committed file "unrelated.py" with content
      """
      def add_to_list(item, items=[]):
          items.append(item)
          return items
      """
    And a committed file "removed.py" with content
      """
      def add_to_list(item, items=[]):
          items.append(item)
          return items
      """

  Scenario: uncommitted deletion
    Given I delete file "removed.py"
    When executing "trident fix-unsafe --show=verbose"
    Then it prints to STDERR
      """
      running 0 tasks
      """
    And it prints nothing to STDOUT
    And it does not print
      """
      unsafe-fix Python
      """
    And the exit code is 0
    And all files are unchanged
    And it runs the Git commands
      """
      git rev-parse --is-inside-work-tree
      git status --porcelain=v1 -z --no-renames --untracked-files=all
      """

  Scenario: uncommitted deletion next to a changed file
    Given a file "untracked.py" with content
      """
      def add_to_list(item, items=[]):
          items.append(item)
          return items
      """
    And I delete file "removed.py"
    When executing "trident fix-unsafe --show=verbose"
    Then it prints to STDERR
      """
      1 Python
      running 1 tasks
      """
    And it prints the block matching
      """
      unsafe-fix Python \(Ruff\)
      .*ruff(.exe)? check --fix --unsafe-fixes untracked.py$
      Found 1 error \(1 fixed, 0 remaining\)\.
      format Python \(Ruff\)
      .*ruff(.exe)? format untracked.py$
      1 file left unchanged
      """
    And the exit code is 0
    And file "untracked.py" now has content
      """
      def add_to_list(item, items=None):
          if items is None:
              items = []
          items.append(item)
          return items
      """
    And file "unrelated.py" is unchanged
    And it runs the Git commands
      """
      git rev-parse --is-inside-work-tree
      git status --porcelain=v1 -z --no-renames --untracked-files=all
      """

  Scenario: deletion committed on the feature branch
    Given I ran "git checkout -b feature"
    And I delete file "removed.py"
    And I ran "git add -A"
    And I ran "git commit -m delete"
    When executing "trident fix-unsafe --show=verbose"
    Then it prints to STDERR
      """
      running 0 tasks
      """
    And it prints nothing to STDOUT
    And it does not print
      """
      unsafe-fix Python
      """
    And the exit code is 0
    And all files are unchanged
    And it runs the Git commands
      """
      git rev-parse --is-inside-work-tree
      git status --porcelain=v1 -z --no-renames --untracked-files=all
      git town config get-parent
      git symbolic-ref --short refs/remotes/origin/HEAD
      git rev-parse --verify --quiet refs/heads/main
      git merge-base HEAD main
      git diff -z --name-status --no-renames {SHA}...HEAD
      """
