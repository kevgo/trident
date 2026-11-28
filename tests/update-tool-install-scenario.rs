//! Lists all tools that the end-to-end tests use in the "run-that-app" file
//! of the scenario that installs them, so that CI can pre-install all tools
//! before running the rest of the end-to-end tests.

use std::collections::BTreeMap;
use std::fmt::Write as _;
use std::fs;
use std::path::{Path, PathBuf};

/// the feature file containing the scenario that installs all tools
const TARGET_FILE: &str = "features/commands/install/install.feature";

/// the scenario in [`TARGET_FILE`] that installs all tools
const TARGET_SCENARIO: &str = "Scenario: all tools that the end-to-end tests use";

const RUN_THAT_APP_STEP: &str = r#"file "run-that-app" with content"#;
const DOCSTRING: &str = "\"\"\"";

/// the versions of a tool, and the feature files that use them
type Tools = BTreeMap<String, BTreeMap<String, Vec<String>>>;

#[test]
fn install_feature_lists_all_tools() {
    let root = Path::new(env!("CARGO_MANIFEST_DIR"));
    let target_path = root.join(TARGET_FILE);
    let mut tools = Tools::new();
    for path in feature_files(&root.join("features")) {
        if path == target_path {
            // the target file lists the tools we want to generate, and test-specific tools
            continue;
        }
        let content = fs::read_to_string(&path).expect("read feature file");
        let display = path
            .strip_prefix(root)
            .unwrap_or(&path)
            .display()
            .to_string();
        collect_tools(&content, &display, &mut tools);
    }
    let tool_lines = match tool_lines(&tools) {
        Ok(lines) => lines,
        Err(msg) => panic!("{msg}"),
    };
    let original = fs::read_to_string(&target_path).expect("read target feature file");
    let updated = match replace_tools(&original, &tool_lines) {
        Ok(updated) => updated,
        Err(msg) => panic!("{TARGET_FILE}: {msg}"),
    };
    if updated != original {
        fs::write(&target_path, updated).expect("write target feature file");
    }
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

/// indicates whether the given line is a step that creates a "run-that-app" file
fn is_run_that_app_step(line: &str) -> bool {
    let trimmed = line.trim();
    (trimmed.starts_with("Given ") || trimmed.starts_with("And "))
        && trimmed.ends_with(RUN_THAT_APP_STEP)
}

/// adds the tools in all "run-that-app" docstrings of the given feature file content to the given tools
fn collect_tools(content: &str, filename: &str, tools: &mut Tools) {
    let mut lines = content.lines();
    while let Some(line) = lines.next() {
        if !is_run_that_app_step(line) {
            continue;
        }
        if lines.next().is_none_or(|opener| opener.trim() != DOCSTRING) {
            continue;
        }
        for line in lines.by_ref() {
            let trimmed = line.trim();
            if trimmed == DOCSTRING {
                break;
            }
            if trimmed.is_empty() || trimmed.starts_with('#') {
                continue;
            }
            let (name, versions) = trimmed.split_once(' ').unwrap_or((trimmed, ""));
            let users = tools
                .entry(name.to_string())
                .or_default()
                .entry(versions.trim().to_string())
                .or_default();
            if !users.iter().any(|user| user == filename) {
                users.push(filename.to_string());
            }
        }
    }
}

/// provides the sorted "run-that-app" lines for the given tools,
/// or an error if the tests use a tool in different versions
fn tool_lines(tools: &Tools) -> Result<Vec<String>, String> {
    let mut lines = Vec::with_capacity(tools.len());
    let mut conflicts = String::new();
    for (name, versions) in tools {
        if versions.len() > 1 {
            let _ = writeln!(conflicts, "\n{name}:");
            for (version, users) in versions {
                let _ = writeln!(conflicts, "  {version}: {}", users.join(", "));
            }
            continue;
        }
        if let Some(version) = versions.keys().next() {
            lines.push(format!("{name} {version}").trim_end().to_string());
        }
    }
    if !conflicts.is_empty() {
        return Err(format!(
            "The end-to-end tests use these tools in different versions.\n\
             A run-that-app file can install only one version per tool,\n\
             so {TARGET_FILE} cannot install all of them.\n\
             Please use the same version in all feature files.\n{conflicts}"
        ));
    }
    lines.sort_unstable();
    Ok(lines)
}

/// replaces the content of the "run-that-app" docstring in [`TARGET_SCENARIO`] with the given lines
fn replace_tools(source: &str, tool_lines: &[String]) -> Result<String, String> {
    let mut result = String::with_capacity(source.len());
    let mut lines = source.lines();
    let mut in_target_scenario = false;
    let mut replaced = false;
    while let Some(line) = lines.next() {
        push_line(&mut result, line);
        let trimmed = line.trim();
        if trimmed.starts_with("Scenario") {
            in_target_scenario = trimmed == TARGET_SCENARIO;
        }
        if !in_target_scenario || replaced || !is_run_that_app_step(line) {
            continue;
        }
        let Some(opener) = lines.next() else {
            break;
        };
        push_line(&mut result, opener);
        if opener.trim() != DOCSTRING {
            continue;
        }
        let indent = &opener[..opener.len() - opener.trim_start().len()];
        for tool_line in tool_lines {
            push_line(&mut result, &format!("{indent}{tool_line}"));
        }
        for inner in lines.by_ref() {
            if inner.trim() == DOCSTRING {
                push_line(&mut result, inner);
                break;
            }
        }
        replaced = true;
    }
    if !replaced {
        return Err(format!(
            "cannot find a \"run-that-app\" file in \"{TARGET_SCENARIO}\""
        ));
    }
    if !source.ends_with('\n') && result.ends_with('\n') {
        result.pop();
    }
    Ok(result)
}

fn push_line(result: &mut String, line: &str) {
    result.push_str(line);
    result.push('\n');
}

#[cfg(test)]
mod tests {
    use super::{Tools, collect_tools, replace_tools, tool_lines};

    #[test]
    fn collects_tools_from_all_step_variants() {
        let give = r#"
  Scenario: one
    Given a file "run-that-app" with content
      """
      # comment

      taplo 0.10.0
      """
    And a committed file "run-that-app" with content
      """
      biome 2.4.0
      """
    And a file "other" with content
      """
      ruff 0.15.16
      """
"#;
        let mut tools = Tools::new();
        collect_tools(give, "one.feature", &mut tools);
        let have = tool_lines(&tools).unwrap();
        pretty::assert_eq!(have, vec!["biome 2.4.0", "taplo 0.10.0"]);
    }

    #[test]
    fn deduplicates_tools() {
        let give = r#"
    Given a file "run-that-app" with content
      """
      taplo 0.10.0
      """
"#;
        let mut tools = Tools::new();
        collect_tools(give, "one.feature", &mut tools);
        collect_tools(give, "one.feature", &mut tools);
        collect_tools(give, "two.feature", &mut tools);
        let have = tool_lines(&tools).unwrap();
        pretty::assert_eq!(have, vec!["taplo 0.10.0"]);
    }

    #[test]
    fn rejects_different_versions_of_a_tool() {
        let mut tools = Tools::new();
        collect_tools(
            "Given a file \"run-that-app\" with content\n\"\"\"\ntaplo 0.10.0\n\"\"\"\n",
            "one.feature",
            &mut tools,
        );
        collect_tools(
            "Given a file \"run-that-app\" with content\n\"\"\"\ntaplo 0.9.0\n\"\"\"\n",
            "two.feature",
            &mut tools,
        );
        let err = tool_lines(&tools).unwrap_err();
        assert!(
            err.contains("taplo:\n  0.10.0: one.feature\n  0.9.0: two.feature"),
            "{err}"
        );
    }

    #[test]
    fn replaces_only_the_target_scenario() {
        let give = r#"Feature: install

  Scenario: all tools that the end-to-end tests use
    Given a file "run-that-app" with content
      """
      old 1.0.0
      """
    When executing "trident install"

  Scenario: unknown tool
    Given a file "run-that-app" with content
      """
      zonk 1.0.0
      """
"#;
        let want = r#"Feature: install

  Scenario: all tools that the end-to-end tests use
    Given a file "run-that-app" with content
      """
      biome 2.4.0
      taplo 0.10.0
      """
    When executing "trident install"

  Scenario: unknown tool
    Given a file "run-that-app" with content
      """
      zonk 1.0.0
      """
"#;
        let tools = vec!["biome 2.4.0".to_string(), "taplo 0.10.0".to_string()];
        let have = replace_tools(give, &tools).unwrap();
        pretty::assert_eq!(have, want);
    }

    #[test]
    fn missing_target_scenario() {
        let give = "Feature: install\n\n  Scenario: other\n";
        assert!(replace_tools(give, &[]).is_err());
    }
}
