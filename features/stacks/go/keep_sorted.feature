Feature: sort Go files before formatting them

  Scenario: unsorted and unformatted Go
    Given a file "go.mod" with content
      """
      module example.com/demo
      go 1.21
      """
    And a file "run-that-app" with content
      """
      delete-empty-folders 0.0.2
      gofumpt 0.10.0
      keep-sorted 0.9.1
      ripgrep 15.2.0
      """
    And a file "trident.json" with content
      """
      {
        "ignore-files": ["trident.json"],
        "applications": {
          "keep-sorted": {
            "enabled": true
          }
        }
      }
      """
    And a file "main.go" with unix newlines
      """
      package main

      var ages = map[string]int{
      	// keep-sorted start
      	"charlie": 3,

      	"bo": 2,
      	"al": 1,
      	// keep-sorted end
      }
      """
    When executing "trident fix --show=verbose"
    Then it prints to STDERR
      """
      1 Go
      running 3 tasks
      """
    And it prints the lines matching
      """
      fix all \(delete empty folders\)
      delete-empty-folders(\.exe)?$
      fix Go \(keep-sorted\)
      keep-sorted(\.exe)? main.go$
      fix Go \(gofumpt\)
      gofumpt(\.exe)? -l -w main.go$
      main.go
      """
    And the exit code is 0
    And file "main.go" now has content
      """
      package main

      var ages = map[string]int{
      	// keep-sorted start

      	"al":      1,
      	"bo":      2,
      	"charlie": 3,
      	// keep-sorted end
      }
      """
    And it runs the Git commands
      """
      git rev-parse --is-inside-work-tree
      """
