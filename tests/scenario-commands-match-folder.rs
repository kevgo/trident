//! Verifies that the scenarios in "features/commands/<command>/" execute "trident <command>".
//!
//! The folder name determines the Trident command: underscores become dashes
//! (`fix_unsafe` --> `fix-unsafe`), and namespaced commands match their namespace
//! (`init` --> `init:claude`, `init:config`, `init:githook`).

use std::fmt::Write as _;
use std::fs;
use std::path::{Path, PathBuf};

/// the folder containing the end-to-end tests for the individual Trident commands
const COMMANDS_DIR: &str = "features/commands";

/// the Gherkin keywords that a step can start with
const STEP_KEYWORDS: &[&str] = &["Given ", "When ", "Then ", "And ", "But ", "* "];

#[test]
fn scenarios_execute_the_command_of_their_folder() {
    let root = Path::new(env!("CARGO_MANIFEST_DIR"));
    let commands_dir = root.join(COMMANDS_DIR);
    let mut problems = String::new();
    for path in feature_files(&commands_dir) {
        let Some(folder) = command_folder(&commands_dir, &path) else {
            continue;
        };
        let content = fs::read_to_string(&path).expect("read feature file");
        let display = path.strip_prefix(root).unwrap_or(&path).display();
        for (line_no, line) in content.lines().enumerate() {
            let Some(command) = executed_trident_command(line) else {
                continue;
            };
            if !command_matches_folder(command, &folder) {
                let _ = writeln!(
                    problems,
                    "{display}:{}: executes \"trident {command}\" but should execute \"trident {}\"",
                    line_no + 1,
                    expected_command(&folder),
                );
            }
        }
    }
    assert!(
        problems.is_empty(),
        "scenarios execute the wrong Trident command:\n\n{problems}"
    );
}

fn feature_files(dir: &Path) -> Vec<PathBuf> {
    let mut result = Vec::new();
    collect_feature_files(dir, &mut result);
    result.sort_unstable();
    result
}

fn collect_feature_files(dir: &Path, result: &mut Vec<PathBuf>) {
    for entry in fs::read_dir(dir).expect("read features directory") {
        let path = entry.expect("read directory entry").path();
        if path.is_dir() {
            collect_feature_files(&path, result);
        } else if path.extension().is_some_and(|ext| ext == "feature") {
            result.push(path);
        }
    }
}

/// provides the name of the folder directly under `commands_dir` that contains the given feature file
fn command_folder(commands_dir: &Path, path: &Path) -> Option<String> {
    let relative = path.strip_prefix(commands_dir).ok()?;
    let mut components = relative.components();
    let folder = components.next()?;
    // feature files directly inside the commands folder don't belong to a command
    components.next()?;
    Some(folder.as_os_str().to_string_lossy().into_owned())
}

/// provides the Trident command that the given folder name tests
fn expected_command(folder: &str) -> String {
    folder.replace('_', "-")
}

/// provides the subcommand that the given step executes, if it is an `executing "trident ..."` step
fn executed_trident_command(line: &str) -> Option<&str> {
    let trimmed = line.trim_start();
    let step = STEP_KEYWORDS
        .iter()
        .find_map(|keyword| trimmed.strip_prefix(keyword))?;
    let quoted = step.strip_prefix("executing \"")?;
    let (command_line, _) = quoted.split_once('"')?;
    let mut words = command_line.split_whitespace();
    if words.next()? != "trident" {
        return None;
    }
    Some(words.next().unwrap_or_default())
}

/// indicates whether the given subcommand is the one that the given folder tests
fn command_matches_folder(command: &str, folder: &str) -> bool {
    let expected = expected_command(folder);
    command == expected
        || command
            .strip_prefix(&expected)
            .is_some_and(|rest| rest.starts_with(':'))
}

#[cfg(test)]
mod tests {
    use super::{command_matches_folder, executed_trident_command};

    #[test]
    fn executed_command() {
        let tests = [
            (
                r#"    When executing "trident lint --show=verbose""#,
                Some("lint"),
            ),
            (
                r#"    And executing "trident init:githook --force""#,
                Some("init:githook"),
            ),
            (r#"When executing "trident""#, Some("")),
            (r#"    When executing "git status""#, None),
            (r#"    When executing "tridentx lint""#, None),
            (r#"    Given a file "trident.json" with content"#, None),
            (r#"Feature: "trident lint" lints files"#, None),
        ];
        for (give, want) in tests {
            let have = executed_trident_command(give);
            assert_eq!(have, want, "{give}");
        }
    }

    #[test]
    fn matches_folder() {
        let tests = [
            ("lint", "lint", true),
            ("fix-unsafe", "fix_unsafe", true),
            ("init:githook", "init", true),
            ("init:claude", "init", true),
            ("lint", "postedit", false),
            ("fix", "fix_unsafe", false),
            ("fix-unsafe", "fix", false),
            ("initialize", "init", false),
            ("", "lint", false),
        ];
        for (command, folder, want) in tests {
            let have = command_matches_folder(command, folder);
            assert_eq!(have, want, "command {command:?} in folder {folder:?}");
        }
    }
}
