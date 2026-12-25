Feature: "trident fix-unsafe --scope" selects which files to fix

  Background:
    Given a Git repository
    And a committed file "run-that-app" with content
      """
      delete-empty-folders 0.0.2
      ruff 0.15.16
      taplo 0.10.0
      """
    And a committed file "ruff.toml" with content
      """
      [lint]
      extend-select = ["B006"]
      """
    And a committed file "on-main.py" with content
      """
      def add_to_list(item, items=[]):
          items.append(item)
          return items
      """
    And I ran "git checkout -b feature"
    And a committed file "committed-on-branch.py" with content
      """
      def add_to_list(item, items=[]):
          items.append(item)
          return items
      """
    And a file "untracked.py" with content
      """
      def add_to_list(item, items=[]):
          items.append(item)
          return items
      """

  Scenario: --scope=uncommitted fixes only uncommitted files
    When executing "trident fix-unsafe --scope=uncommitted --show=verbose"
    Then it prints to STDERR
      """
      1 Python
      running 1 tasks
      """
    And it prints the lines matching
      """
      unsafe-fix Python \(Ruff\)
      ruff(\.exe)? check --fix --unsafe-fixes untracked.py$
      Found 1 error \(1 fixed, 0 remaining\).
      format Python \(Ruff\)
      ruff(\.exe)? format untracked.py$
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
    And file "committed-on-branch.py" is unchanged
    And file "on-main.py" is unchanged
    And it runs the Git commands
      """
      git rev-parse --is-inside-work-tree
      git status --porcelain=v1 -z --no-renames --untracked-files=all
      """

  Scenario: --scope=branch fixes files changed on the current branch
    When executing "trident fix-unsafe --scope=branch --show=verbose"
    Then it prints to STDERR
      """
      2 Python
      running 1 tasks
      """
    And it prints the lines matching
      """
      unsafe-fix Python \(Ruff\)
      ruff(\.exe)? check --fix --unsafe-fixes committed-on-branch.py untracked.py$
      Found 2 errors \(2 fixed, 0 remaining\).
      format Python \(Ruff\)
      ruff(\.exe)? format committed-on-branch.py untracked.py$
      2 files left unchanged
      """
    And the exit code is 0
    And file "committed-on-branch.py" now has content
      """
      def add_to_list(item, items=None):
          if items is None:
              items = []
          items.append(item)
          return items
      """
    And file "untracked.py" now has content
      """
      def add_to_list(item, items=None):
          if items is None:
              items = []
          items.append(item)
          return items
      """
    And file "on-main.py" is unchanged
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

  Scenario: --scope=all fixes all files
    When executing "trident fix-unsafe --scope=all --show=verbose"
    Then it prints to STDERR
      """
      3 Python, 1 TOML
      running 2 tasks
      """
    And it prints the lines matching
      """
      unsafe-fix Python \(Ruff\)
      ruff(\.exe)? check --fix --unsafe-fixes committed-on-branch.py on-main.py untracked.py$
      Found 3 errors \(3 fixed, 0 remaining\).
      format Python \(Ruff\)
      ruff(\.exe)? format committed-on-branch.py on-main.py untracked.py$
      3 files left unchanged
      """
    And it prints the lines matching
      """
      unsafe-fix TOML \(Taplo\)
      taplo(\.exe)? format --force ruff.toml$
      """
    And the exit code is 0
    And file "committed-on-branch.py" now has content
      """
      def add_to_list(item, items=None):
          if items is None:
              items = []
          items.append(item)
          return items
      """
    And file "on-main.py" now has content
      """
      def add_to_list(item, items=None):
          if items is None:
              items = []
          items.append(item)
          return items
      """
    And file "untracked.py" now has content
      """
      def add_to_list(item, items=None):
          if items is None:
              items = []
          items.append(item)
          return items
      """
    And it runs the Git commands
      """
      git rev-parse --is-inside-work-tree
      """
