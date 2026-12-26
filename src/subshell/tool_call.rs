use crate::domain::{FilesNonEmpty, FilesVec, Operation, StackType};
use nonempty::NonEmpty;
use std::fmt::Debug;
use std::process::Command;

/// A tool call as defined by an application.
/// This struct intentionally allows invalid state (empty files)
/// to make it easier for applications to provide their lints and fixes.
/// The Trident framework then filters out calls without files later.
/// This setup avoids code duplication.
#[derive(Debug)]
pub struct ToolCall {
    pub operation: Operation,
    pub stack: Option<StackType>,
    pub name: String,
    /// the command to run, without the files to process
    pub command: Command,
    /// the files to process
    /// - `None` = the tool takes no files on the CLI.
    /// - `Some(files)` = the tool takes files on the CLI.
    /// - `Some(empty vec)` = no files to process found --> skip this tool call
    pub files: Option<FilesVec>,
}

impl ToolCall {
    #[must_use]
    pub fn to_tool_call_for_shell(self) -> Option<ToolCallForShell> {
        let ToolCall {
            operation,
            stack,
            name,
            command,
            files,
        } = self;
        let files = match files {
            Some(files) => {
                let files = NonEmpty::from_vec(files.into_vec())?;
                Some(FilesNonEmpty::from(files))
            }
            None => None,
        };
        Some(ToolCallForShell {
            operation,
            stack,
            name,
            command,
            files,
        })
    }
}

#[derive(Debug)]
pub struct ToolCallForShell {
    pub operation: Operation,
    pub stack: Option<StackType>,
    pub name: String,
    /// the command to run, without the files to process
    pub command: Command,
    /// the files to process, `None` = the tool takes no files on the CLI
    pub files: Option<FilesNonEmpty>,
}

impl From<ToolCallForShell> for conc::Executable {
    fn from(value: ToolCallForShell) -> Self {
        let ToolCallForShell {
            operation,
            stack,
            name,
            mut command,
            files,
        } = value;
        if let Some(files) = files {
            command.args(files.into_strings());
        }
        conc::Executable {
            name: conc_name(operation, stack, &name),
            command,
        }
    }
}

fn conc_name(operation: Operation, stack: Option<StackType>, name: &str) -> String {
    match stack {
        Some(stack) => format!("{operation} {stack} ({name})"),
        None => format!("{operation} all ({name})"),
    }
}

#[cfg(test)]
mod tests {

    mod conc_name {
        use super::super::conc_name;
        use crate::domain::{Operation, StackType};

        #[test]
        fn with_stack() {
            let have = conc_name(Operation::Lint, Some(StackType::Rust), "clippy");
            let want = "lint Rust (clippy)";
            assert_eq!(have, want);
        }

        #[test]
        fn no_stack() {
            let have = conc_name(Operation::Fix, None, "git diff markers");
            let want = "fix all (git diff markers)";
            assert_eq!(have, want);
        }

        #[test]
        fn unsafe_fix() {
            let have = conc_name(Operation::FixUnsafe, Some(StackType::Css), "Biome");
            let want = "unsafe-fix CSS (Biome)";
            assert_eq!(have, want);
        }
    }

    mod debug {
        use crate::domain::{Operation, StackType};
        use crate::subshell::ToolCall;
        use big_s::S;
        use std::process::Command;

        #[test]
        fn with_stack() {
            let mut command = Command::new("echo");
            command.arg("one");
            command.arg("two");
            let give = ToolCall {
                operation: Operation::Fix,
                stack: Some(StackType::Cucumber),
                name: S("my name"),
                command,
                files: None,
            };
            let have = format!("{give:?}");
            let want = S(
                r#"ToolCallFromApp { operation: Fix, stack: Some(Cucumber), name: "my name", command: "echo" "one" "two", files: None }"#,
            );
            assert_eq!(have, want);
        }

        #[test]
        fn no_stack() {
            let mut command = Command::new("echo");
            command.arg("one");
            command.arg("two");
            let give = ToolCall {
                operation: Operation::Fix,
                stack: None,
                name: S("my name"),
                command,
                files: None,
            };
            let have = format!("{give:?}");
            let want = S(
                r#"ToolCallFromApp { operation: Fix, stack: None, name: "my name", command: "echo" "one" "two", files: None }"#,
            );
            assert_eq!(have, want);
        }
    }
}
