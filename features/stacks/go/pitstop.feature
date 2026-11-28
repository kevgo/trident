Feature: pitstop Go

  Background:
    Given a file "go.mod" with content
      """
      module example.com/demo
      go 1.27
      """
    And a file "run-that-app" with content
      """
      delete-empty-folders 0.0.2
      gofumpt 0.10.0
      golangci-lint 2.15.0
      """

  Scenario: unformatted Go
    Given a file "main.go" with unix newlines
      """
      package main
      import "fmt"
      func main() {
      fmt.Println("Hello")
      }
      """
    When executing "trident pitstop --show=output"
    Then it prints to STDERR
      """
      1 Go
      running 3 tasks
      """
    And it prints the lines
      """
      fix Go (gofumpt)
      main.go
      lint Go (golangci-lint)
      """
    And the exit code is 0
    And file "main.go" now has content
      """
      package main

      import "fmt"

      func main() {
      \tfmt.Println("Hello")
      }
      """
    And it runs the Git commands
      """
      git rev-parse --is-inside-work-tree
      """

  Scenario: unformatted Go with lint errors
    Given a file "main.go" with unix newlines
      """
      package main
      import "fmt"
      func main() {
      	fmt.Printf(    "Hello")
      }
      """
    And a file "other.go" with unix newlines
      """
      package other
      import "fmt"
      func main() {
      fmt.Printf(    "Other")
      }
      """
    When executing "trident pitstop --show=output"
    Then it prints to STDERR
      """
      2 Go
      running 3 tasks
      """
    And it prints the block
      """
      found packages main (main.go) and other (other.go)
      """
    And it prints the lines matching
      """
      fix Go \(gofumpt\)
      lint Go \(golangci-lint\)
      .*found packages main \(main.go\) and other \(other.go\) in .*
      """
    And the exit code is failure
    And file "main.go" now has content
      """
      package main

      import "fmt"

      func main() {
      \tfmt.Printf("Hello")
      }
      """
    And file "other.go" now has content
      """
      package other

      import "fmt"

      func main() {
      \tfmt.Printf("Other")
      }
      """
    And it runs the Git commands
      """
      git rev-parse --is-inside-work-tree
      """
