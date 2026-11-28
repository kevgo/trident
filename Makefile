RUN_THAT_APP_VERSION = 0.42.6

ifeq ($(OS),Windows_NT)
  EXE = .exe
else
  EXE =
endif

RTA          = tools/rta@$(RUN_THAT_APP_VERSION)$(EXE)
BIOME        = $(RTA) biome
CONTEST      = $(RTA) contest
GHOKIN       = $(RTA) ghokin
RIPGREP      = $(RTA) ripgrep
RUMDL        = $(RTA) rumdl
TRIDENT      = target/debug/trident$(EXE)

build:  # builds the project in debug mode
	cargo build

build-release:	# builds the project in release mode
	cargo build --release

ci: build  # run the full CI pipeline
	$(TRIDENT) ci

contest: ${RTA}
	$(CONTEST)

cuke: build-release build-git-double  # runs all end-to-end tests
	cargo test --test=cuke -- --tags "not @online"

cuke-slow: build-release build-git-double  # runs the end-to-end tests one by one
	cargo test --test=cuke -- --tags "not @online" --concurrency 1

cuke-install-tools: build-release build-git-double  # installs all tools that the end-to-end tests use
	cargo test --test=cuke -- --name "all tools that the end-to-end tests use"

cuke-online: build-release build-git-double  # runs the end-to-end tests online
	cargo test --test=cuke -- --tags @online --concurrency 1

cuke-update-git: build-release build-git-double  # updates the "it runs the Git commands" blocks in the end-to-end tests
	TRIDENT_UPDATE_GIT=1 cargo test --test=cuke -- --concurrency 1

cuke-update-output: build-release build-git-double  # updates the "it prints the lines" blocks in the end-to-end tests
	TRIDENT_UPDATE_OUTPUT=1 cargo test --test=cuke -- --concurrency 1

cuke-all: build-release build-git-double  # runs all end-to-end tests including the ones making network calls
	cargo test --test=cuke -- --concurrency 1

cukethis: build-release build-git-double  # runs only end-to-end tests tagged with @this
	cargo test --test=cuke -- --tags @this

.PHONY: demo
demo:  # runs Trident in the "demo" folder
	cargo build --release --quiet
	(cd demo && ../target/release/trident lint)

export-json-schema: ${RTA}  # writes docs/schema.json
	cargo test --test=export_json_schema --locked --quiet
	$(BIOME) format --write docs/schema.json

install:  # installs Trident into the global path
	cargo install --path . --locked

fix: build  # corrects all auto-fixable issues
	$(TRIDENT) fix --show=names

ghokin: ${RTA}  # format the Cucumber files
	${GHOKIN} fmt replace features/

help:  # prints all available targets
	grep -h -E '^[a-zA-Z_-]+:.*?# .*$$' $(MAKEFILE_LIST) | awk 'BEGIN {FS = ":.*?# "}; {printf "\033[36m%-20s\033[0m %s\n", $$1, $$2}'

lint: build  # runs all linters
	$(TRIDENT) lint --show=names

setup: setup-ci  # install development dependencies on this computer
	cargo install cargo-machete cargo-nextest --locked

setup-ci:  # installs the necessary tools for the CI pipeline
	rustup component add clippy
	rustup toolchain add nightly
	rustup component add rustfmt --toolchain nightly

ps: build  # pitstop, quick checkup during active development
	$(TRIDENT) pitstop

full: build  # run all lints, fixes, and tests on all files
	$(TRIDENT) full

psc: ps cuke  # complete pitstop, runs all fixes, lints, and tests

test: build  ## runs all tests
	$(TRIDENT) test

todo: ${RTA}  # lists all TODOs in the code
	$(RIPGREP) --fixed-strings --glob='!Makefile' 'TODO' || true

unit:  # runs the unit tests
	cargo nextest run --locked --workspace --status-level fail

update-readme-stacks: ${RTA}  # updates the "Supported stacks" section in README.md
	cargo test --test=update_readme_stacks --locked --quiet
	$(RUMDL) fmt --quiet README.md

update: ${RTA}  # updates all dependencies
	cargo install cargo-edit cargo-machete
	cargo machete
	cargo upgrade
	$(RTA) --update

# --- HELPER TARGETS --------------------------------------------------------------------------------------------------------------------------------

${RTA}:
	rm -f tools/rta* || true
	(cd tools && curl https://raw.githubusercontent.com/kevgo/run-that-app/main/download.sh | sh -s -- --version ${RUN_THAT_APP_VERSION} --name rta@${RUN_THAT_APP_VERSION})
	ln -s rta@$(RUN_THAT_APP_VERSION)$(EXE) tools/rta$(EXE)

build-git-double:  # builds the Git double that the end-to-end tests use
	cargo build --release --locked --package=git_double

.DEFAULT_GOAL := help
.SILENT:
