use crate::world::TridentWorld;
use contains_lines::{contains_lines, contains_lines_matching};
use cucumber::gherkin::Step;
use cucumber::then;
use regex::Regex;
use std::path::Path;
use test_helpers::{docstring_body, snapshots, unix_newlines};
use tokio::fs;
use tokio::process::Command;

#[then("all files are unchanged")]
async fn all_files_unchanged(world: &mut TridentWorld) {
    for original in &world.original_files {
        let filepath = world.dir.join(&original.name);
        let have = fs::read_to_string(filepath).await.unwrap_or_else(|err| {
            panic!(
                "cannot read file '{}', which should still exist: {}",
                original.name, err
            );
        });
        assert_eq!(
            have.trim(),
            original.content.trim(),
            "file '{}' was modified\n\nORIGINAL:\n{}\n\nNEW:\n{have}",
            original.name,
            original.content
        );
    }
}

#[then(expr = "file {string} does not exist")]
async fn file_does_not_exist(world: &mut TridentWorld, filename: String) {
    let filepath = world.dir.join(&filename);
    let exists = fs::try_exists(filepath).await.unwrap();
    assert!(!exists);
}

#[then(expr = "file {string} is unchanged")]
async fn file_is_unchanged(world: &mut TridentWorld, filename: String) {
    let original = world
        .original_files
        .iter()
        .find(|f| f.name == filename)
        .expect("file not found in original files");
    let filepath = world.dir.join(&original.name);
    let have = fs::read_to_string(filepath).await.unwrap_or_else(|err| {
        panic!(
            "cannot read file '{}', which should still exist: {}",
            original.name, err
        );
    });
    assert_eq!(
        have.trim(),
        original.content.trim(),
        "file '{}' was modified\n\nORIGINAL:\n{}\n\nNEW:\n{have}",
        original.name,
        original.content
    );
}

#[then(expr = "file {string} now has an additional line matching")]
async fn file_has_additional_line_matching(
    world: &mut TridentWorld,
    step: &Step,
    filename: String,
) {
    let want = docstring_body(step.docstring.as_ref().unwrap());
    let have_old = world.original_file_content(&filename).unwrap_or_default();
    let have_new = world.current_file_content(&filename).await.unwrap();
    if let Err(problem) = test_helpers::has_additional_lines(have_old, &have_new, &want) {
        panic!("file '{filename}' {problem}\n\nHAVE:\n{have_new}\n\n");
    }
}

#[then(expr = "file {string} now has content")]
async fn file_has_content(world: &mut TridentWorld, step: &Step, filename: String) {
    let want = docstring_body(step.docstring.as_ref().unwrap());
    let filepath = world.dir.join(&filename);
    let have = unix_newlines(&fs::read_to_string(filepath).await.unwrap());
    pretty::assert_eq!(have, want, "\n\nHAVE:\n{have}\n\nWANT:\n{want}\n\n");
}

#[then(expr = "file {string} now matches these lines")]
async fn file_matches_lines(world: &mut TridentWorld, step: &Step, filename: String) {
    let want = docstring_body(step.docstring.as_ref().unwrap());
    let want = want.lines();
    let filepath = world.dir.join(&filename);
    let have = fs::read_to_string(filepath).await.unwrap();
    let have = have.trim().lines();
    for (want_line, have_line) in want.zip(have) {
        if want_line.contains(".*") {
            let regex = Regex::new(want_line).unwrap();
            assert!(
                regex.is_match(have_line),
                "\n\nHAVE:\n{have_line}\n\nWANT:\n{want_line}\n\n"
            );
        } else {
            assert_eq!(
                have_line, want_line,
                "\n\nHAVE:\n{have_line}\n\nWANT:\n{want_line}\n\n"
            );
        }
    }
}

#[then(expr = "file {string} is executable")]
async fn file_is_executable(world: &mut TridentWorld, filename: String) {
    let filepath = world.dir.join(&filename);
    let metadata = fs::metadata(&filepath).await.unwrap();
    assert_executable(&metadata, &filename);
}

#[cfg(unix)]
fn assert_executable(metadata: &std::fs::Metadata, filename: &str) {
    use std::os::unix::fs::PermissionsExt;
    let is_executable = metadata.permissions().mode() & 0o111 != 0;
    assert!(is_executable, "file '{filename}' is not executable");
}

/// Windows has no Unix execute bits; Git hooks and shell scripts still work without them.
#[cfg(not(unix))]
fn assert_executable(metadata: &std::fs::Metadata, filename: &str) {
    assert!(metadata.is_file(), "file '{filename}' is not a file");
}

#[then("it does not print")]
fn it_does_not_print(world: &mut TridentWorld, step: &Step) {
    world.stdout_verified = true;
    world.stderr_verified = true;
    let want = step.docstring.as_ref().unwrap().trim();
    let output = world.output.as_ref().expect("no output");
    let stdout = str::from_utf8(&output.stdout).expect("non-UTF-8 output");
    assert!(
        !stdout.contains(want),
        "output should not contain '{want}'\n\nHAVE:\n{stdout}",
    );
    let stderr = str::from_utf8(&output.stderr).expect("non-UTF-8 output");
    assert!(
        !stderr.contains(want),
        "output should not contain '{want}'\n\nHAVE:\n{stderr}",
    );
}

#[then("it does not print any of these lines")]
fn it_does_not_print_the_lines(world: &mut TridentWorld, step: &Step) {
    world.stdout_verified = true;
    let want = step.docstring.as_ref().unwrap().trim();
    let output = world.output.as_ref().expect("no command run");
    let stdout = str::from_utf8(&output.stdout).expect("non-UTF-8 output");
    for want_line in want.lines() {
        assert!(!stdout.contains(want_line), "STDOUT contains '{want_line}'");
    }
}

#[then("it does not print a block matching")]
fn it_does_not_print_a_block_matching(world: &mut TridentWorld, step: &Step) {
    world.stdout_verified = true;
    let want = step.docstring.as_ref().unwrap().trim();
    let output = world.output.as_ref().expect("no command run");
    let stripped = strip_ansi_escapes::strip(&output.stdout);
    let stdout = str::from_utf8(&stripped).expect("non-UTF-8 output");
    assert!(
        !Regex::new(want).unwrap().is_match(stdout),
        "output does match the block\n\nHAVE:\n{stdout}\n\nWANT (regex):\n{want}\n\n"
    );
}

#[then("it runs the Git commands")]
fn it_runs_the_git_commands(world: &mut TridentWorld, step: &Step) {
    world.git_commands_verified = true;
    let want = step.docstring.as_ref().unwrap().trim();
    let have = world.git_commands().join("\n");
    if snapshots::update_git() {
        if have != want {
            let path = world.feature_path.clone().unwrap();
            let display_path = path.strip_prefix(&world.cwd).unwrap_or(&path);
            // starts with a newline to not append to the dots that the DotWriter prints
            println!(
                "\nupdating the Git commands in {}:{}",
                display_path.display(),
                step.position.line
            );
            snapshots::queue_update(snapshots::SnapshotEdit {
                path,
                step_line: step.position.line,
                new_content: have,
            });
        }
        return;
    }
    pretty::assert_eq!(want, have, "unexpected Git commands");
}

#[then("it runs no Git commands")]
fn it_runs_no_git_commands(world: &mut TridentWorld) {
    world.git_commands_verified = true;
    let have = world.git_commands();
    assert!(
        have.is_empty(),
        "expected no Git commands but Trident ran:\n\n{}",
        have.join("\n")
    );
}

#[then("it prints")]
fn it_prints(world: &mut TridentWorld, step: &Step) {
    world.stdout_verified = true;
    let want = step.docstring.as_ref().unwrap().trim();
    let output = world.output.as_ref().expect("no command run");
    let stripped = strip_ansi_escapes::strip(&output.stdout);
    let stdout = str::from_utf8(&stripped).expect("non-UTF-8 output");
    pretty::assert_eq!(stdout.trim(), want);
}

#[then("it prints nothing to STDOUT")]
fn it_prints_nothing_to_stdout(world: &mut TridentWorld) {
    world.stdout_verified = true;
    let output = world.output.as_ref().expect("no command run");
    let stripped = strip_ansi_escapes::strip(&output.stdout);
    let stdout = str::from_utf8(&stripped).expect("non-UTF-8 output");
    pretty::assert_eq!(stdout, "");
}

#[then("it prints nothing to STDERR")]
fn it_prints_nothing_to_stderr(world: &mut TridentWorld) {
    world.stderr_verified = true;
    let output = world.output.as_ref().expect("no command run");
    let stderr = command_stderr(&output.stderr);
    pretty::assert_eq!(stderr, "");
}

#[then("it prints to STDERR")]
fn it_prints_to_stderr(world: &mut TridentWorld, step: &Step) {
    world.stderr_verified = true;
    let want = step.docstring.as_ref().unwrap().trim();
    let output = world.output.as_ref().expect("no command run");
    let stderr = command_stderr(&output.stderr);
    pretty::assert_eq!(want, stderr.trim());
}

#[then("it prints this regex to STDERR")]
fn it_prints_this_regex_to_stderr(world: &mut TridentWorld, step: &Step) {
    world.stderr_verified = true;
    let want = step.docstring.as_ref().unwrap().trim();
    let output = world.output.as_ref().expect("no command run");
    let stderr = command_stderr(&output.stderr);
    assert!(
        Regex::new(&format!(r"\A(?:{want})\z"))
            .unwrap()
            .is_match(stderr.trim()),
        "STDERR does not match the regex\n\nHAVE:\n{stderr}\n\nWANT (regex):\n{want}\n\n"
    );
}

#[then("it prints the block")]
fn it_prints_the_block(world: &mut TridentWorld, step: &Step) {
    world.stdout_verified = true;
    let want = step.docstring.as_ref().unwrap().trim();
    let output = world.output.as_ref().expect("no command run");
    let stripped = strip_ansi_escapes::strip(&output.stdout);
    let stdout = str::from_utf8(&stripped).expect("non-UTF-8 output");
    assert!(
        stdout.contains(want),
        "output does not contain the block\n\nHAVE:\n{stdout}\n\n"
    );
}

#[then("it prints the block matching")]
fn it_prints_the_block_matching(world: &mut TridentWorld, step: &Step) {
    world.stdout_verified = true;
    let want = step.docstring.as_ref().unwrap().trim();
    let output = world.output.as_ref().expect("no command run");
    let stripped = strip_ansi_escapes::strip(&output.stdout);
    let stdout = str::from_utf8(&stripped).expect("non-UTF-8 output");
    assert!(
        Regex::new(&format!("(?mR){want}"))
            .unwrap()
            .is_match(stdout),
        "output does not match the block\n\nHAVE:\n{stdout}\n\nWANT (regex):\n{want}\n\n"
    );
}

#[then("it prints the lines")]
fn it_prints_the_lines(world: &mut TridentWorld, step: &Step) {
    world.stdout_verified = true;
    let want = step.docstring.as_ref().unwrap().trim();
    let output = world.output.as_ref().expect("no command run");
    let stripped = strip_ansi_escapes::strip(&output.stdout);
    let stdout = str::from_utf8(&stripped).expect("non-UTF-8 output");
    if snapshots::update_output() {
        if stdout != want {
            let path = world
                .feature_path
                .clone()
                .expect("the feature file path is unknown, is the `before` hook wired up?");
            snapshots::queue_update(snapshots::SnapshotEdit {
                path,
                step_line: step.position.line,
                new_content: stdout.to_string(),
            });
        }
        return;
    }
    let missing = contains_lines(stdout, want);
    assert!(
        missing.is_empty(),
        "STDOUT is missing lines:\n\nHAVE:\n{stdout}\n\nWANT:\n{want}\n\nMISSING:\n{}",
        missing.join("\n")
    );
}

#[then("it prints the lines matching")]
fn it_prints_the_lines_matching(world: &mut TridentWorld, step: &Step) {
    world.stdout_verified = true;
    let want = step.docstring.as_ref().unwrap().trim();
    let output = world.output.as_ref().expect("no command run");
    let stripped = strip_ansi_escapes::strip(&output.stdout);
    let stdout = str::from_utf8(&stripped).expect("non-UTF-8 output");
    let missing = contains_lines_matching(stdout, want).unwrap();
    assert!(
        missing.is_empty(),
        "STDOUT is missing lines:\n\nHAVE:\n{stdout}\n\nWANT:\n{want}\n\nMISSING:\n{}",
        missing.join("\n")
    );
}

#[then("it prints the lines to STDERR")]
fn it_prints_the_lines_to_stderr(world: &mut TridentWorld, step: &Step) {
    world.stderr_verified = true;
    let want = step.docstring.as_ref().unwrap().trim();
    let output = world.output.as_ref().expect("no command run");
    let stderr = command_stderr(&output.stderr);
    let missing = contains_lines(&stderr, want);
    assert!(
        missing.is_empty(),
        "STDERR is missing lines:\n\nHAVE:\n{stderr}\n\nWANT:\n{want}\n\nMISSING:\n{}",
        missing.join("\n")
    );
}

#[then("it prints only these lines in any order")]
fn prints_lines_any_order(world: &mut TridentWorld, step: &Step) {
    world.stdout_verified = true;
    let mut want = step.docstring.as_ref().unwrap()[1..]
        .lines()
        .collect::<Vec<&str>>();
    let output = world.output.as_ref().expect("no command run");
    let stripped = strip_ansi_escapes::strip(&output.stdout);
    let stdout = str::from_utf8(&stripped).expect("non-UTF-8 output");
    let mut have = stdout.lines().collect::<Vec<&str>>();
    let compare_result = test_helpers::compare_lines_any_order(&mut have, &mut want);
    assert!(
        compare_result.success(),
        "{}\nHAVE:\n{stdout}",
        compare_result.message()
    );
}

#[then("it prints only these regexes in any order")]
fn prints_regexes_any_order(world: &mut TridentWorld, step: &Step) {
    world.stdout_verified = true;
    let want = step.docstring.as_ref().unwrap()[1..]
        .lines()
        .collect::<Vec<&str>>();
    let output = world.output.as_ref().expect("no command run");
    let stripped = strip_ansi_escapes::strip(&output.stdout);
    let stdout = str::from_utf8(&stripped).expect("non-UTF-8 output");
    let have = stdout.lines().collect::<Vec<&str>>();
    let compare_result = test_helpers::compare_regexes_any_order(&have, &want);
    assert!(
        compare_result.success(),
        "{}\nHAVE:\n{stdout}",
        compare_result.message()
    );
}

#[then(expr = "the exit code is {int}")]
fn exit_code(world: &mut TridentWorld, want: i32) {
    assert_eq!(world.exit_code(), want);
}

#[then(expr = "the exit code is failure")]
fn exit_code_failure(world: &mut TridentWorld) {
    assert!(world.exit_code() != 0);
}

#[then(expr = "the staged changes are")]
async fn the_staged_changes_are(world: &mut TridentWorld, step: &Step) {
    let want = step.docstring.as_ref().unwrap().trim();
    let have = staged_changes(&world.dir).await;
    assert_eq!(have.trim(), want.trim());
}

#[then(expr = "the unstaged changes are")]
async fn the_unstaged_changes_are(world: &mut TridentWorld, step: &Step) {
    let want = step.docstring.as_ref().unwrap().trim();
    let have = unstaged_changes(&world.dir).await;
    assert_eq!(have.trim(), want.trim());
}

#[then(expr = "there are no staged changes")]
async fn there_are_no_staged_changes(world: &mut TridentWorld) {
    let want = "";
    let have = staged_changes(&world.dir).await;
    assert_eq!(have.trim(), want.trim());
}

#[then(expr = "there are no unstaged changes")]
async fn there_are_no_unstaged_changes(world: &mut TridentWorld) {
    let want = "";
    let have = unstaged_changes(&world.dir).await;
    assert_eq!(have.trim(), want.trim());
}

/// Trident's stderr with Git's line-ending warnings removed.
///
/// Git for Windows defaults to `core.autocrlf=true`, so `git add` warns that
/// LF will be replaced by CRLF. Trident inherits that stderr. Linux Git does
/// not emit the warning, and the rest of the suite relies on autocrlf staying
/// at the machine default (turning it off makes `git diff --check` fail on
/// CRLF files). Drop only these lines so stderr assertions match on both.
fn command_stderr(stderr: &[u8]) -> String {
    let stripped = strip_ansi_escapes::strip(stderr);
    let text = str::from_utf8(&stripped).expect("non-UTF-8 output");
    text.lines()
        .filter(|line| !is_git_line_ending_warning(line))
        .collect::<Vec<_>>()
        .join("\n")
}

fn is_git_line_ending_warning(line: &str) -> bool {
    let Some(rest) = line.strip_prefix("warning: in the working copy of '") else {
        return false;
    };
    let Some((_, message)) = rest.split_once("', ") else {
        return false;
    };
    message == "LF will be replaced by CRLF the next time Git touches it"
        || message == "CRLF will be replaced by LF the next time Git touches it"
}

async fn staged_changes(dir: &Path) -> String {
    let output = Command::new("git")
        .arg("diff")
        .arg("--staged")
        .current_dir(dir)
        .output()
        .await
        .unwrap();
    let stdout = strip_ansi_escapes::strip(&output.stdout);
    String::from_utf8_lossy(&stdout)
        .replace("\n \n", "\n\n")
        .replace("\n\n", "\n")
}

async fn unstaged_changes(dir: &Path) -> String {
    let output = Command::new("git")
        .arg("diff")
        .current_dir(dir)
        .output()
        .await
        .unwrap();
    let stdout = strip_ansi_escapes::strip(&output.stdout);
    String::from_utf8_lossy(&stdout)
        .replace("\n \n", "\n\n")
        .replace("\n\n", "\n")
}
