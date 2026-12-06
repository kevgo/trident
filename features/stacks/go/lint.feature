Feature: lint Go

  Background:
    Given a file "go.mod" with content
      """
      module example.com/demo
      go 1.27
      """
    And a file "run-that-app" with content
      """
      delete-empty-folders 0.0.2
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
    When executing "trident lint --show=verbose"
    Then it prints to STDERR
      """
      1 Go
      running 1 tasks
      """
    And it prints the lines matching
      """
      lint Go \(golangci-lint\)
      golangci-lint(\.exe)? run --allow-parallel-runners$
      """
    And the exit code is 0
    And file "main.go" is unchanged
    And it runs the Git commands
      """
      git rev-parse --is-inside-work-tree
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
    When executing "trident lint --show=verbose"
    Then it prints to STDERR
      """
      1 Go
      running 1 tasks
      """
    And it prints the block
      """
      string literal not terminated
      """
    And it prints the lines matching
      """
      lint Go \(golangci-lint\)
      golangci-lint(\.exe)? run --allow-parallel-runners$
      """
    And the exit code is failure
    And file "main.go" is unchanged
    And it runs the Git commands
      """
      git rev-parse --is-inside-work-tree
      """
