# Developer instructions

## Quickstart

- install Rust via [rustup](https://rustup.rs)
- set up the development dependencies: `make setup`
- run all tests and fixes: `make ps` (they should all pass)

## End-to-end tests

End-to-end tests are in the `features` folder in [Cucumber](https://cucumber.io)
format.

## Code style

This codebase uses a code style that makes development using AI reliable.

- leans on the typesystem
  and other mechanisms of the Rust language to make illegal states
  unrepresentable
- has an extensive suite of unit and end-to-end tests
