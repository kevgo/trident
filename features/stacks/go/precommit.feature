Feature: precommit Go

  Background:
    Given a Git repository
    And a file "go.mod" with content
      """
      module example.com/demo
      go 1.21
      """
    And a file "run-that-app" with content
      """
      delete-empty-folders 0.0.2
      gofumpt 0.10.0
      golangci-lint 2.15.0
      """

  Scenario: valid Go
    Given a file "main.go" with unix newlines
      """
      package main

      import "fmt"

      func main() {
      	fmt.Println("Hello, world!")
      }
      """
    And I ran "git add main.go"
    When executing "trident precommit --show=failed"
    Then it prints nothing to STDERR
    And it prints nothing to STDOUT
    And the exit code is 0
    And file "main.go" is unchanged
    And it runs the Git commands
      """
      git rev-parse --is-inside-work-tree
      git status --porcelain=v1 -z --no-renames
      """

  Scenario: unformatted Go
    Given a file "main.go" with unix newlines
      """
      package main
      import "fmt"
      func main() {
      	fmt.Println(    "Hello, world!")
      }
      """
    And a file "other.go" with unix newlines
      """
      package other
      import "fmt"
      func main() {
      	fmt.Println(    "Hello, other!")
      }
      """
    And I ran "git add main.go other.go"
    When executing "trident precommit --show=failed"
    Then it prints nothing to STDERR
    And it prints nothing to STDOUT
    And the exit code is 0
    And file "main.go" now has content
      """
      package main

      import "fmt"

      func main() {
      	fmt.Println("Hello, world!")
      }
      """
    And file "other.go" now has content
      """
      package other

      import "fmt"

      func main() {
      	fmt.Println("Hello, other!")
      }
      """
    And it runs the Git commands
      """
      git rev-parse --is-inside-work-tree
      git status --porcelain=v1 -z --no-renames
      git add -- main.go other.go
      """

  Scenario: invalid Go
    Given a file "main.go" with unix newlines
      """
      package main
      import "fmt"
      func main() {
      	fmt.Println("
      }
      """
    And I ran "git add main.go"
    When executing "trident precommit"
    Then it prints nothing to STDERR
    And it prints the block
      """
      main.go:4:14: string literal not terminated
      """
    And the exit code is 0
    And file "main.go" is unchanged
    And it runs the Git commands
      """
      git rev-parse --is-inside-work-tree
      git status --porcelain=v1 -z --no-renames
      """
