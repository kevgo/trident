pub mod actionlint;
pub mod biome;
pub mod cucumber_sort;
pub mod delete_empty_folders;
pub mod gherkin_lint;
pub mod ghokin;
pub mod git_diff_check;
pub mod gofumpt;
pub mod golangci_lint;
pub mod hadolint;
pub mod keep_sorted;
pub mod pyright;
pub mod ripgrep;
pub mod ruff;
pub mod rumdl;
pub mod shellcheck;
pub mod shfmt;
pub mod sqlfmt;
pub mod taplo;
pub mod tikibase;
pub mod yamlfmt;

use crate::domain::{FilesVec, Operation, Result, StackType, UserError};
use crate::subshell::ToolCall;
use rta::applications::AppDefinition;
use std::process::Command;

/// An RTA application that takes the selected files after its fixed arguments.
struct RtaFileCall<'a> {
    app: &'a dyn AppDefinition,
    /// arguments for the app, without files to process
    args: Vec<String>,
    operation: Operation,
    stack: StackType,
    name: String,
    /// the files to process, will get appended to the args by the Trident engine
    files: FilesVec,
}

impl RtaFileCall<'_> {
    fn resolve(self) -> Result<Option<ToolCall>> {
        let RtaFileCall {
            app,
            args,
            operation,
            stack,
            name,
            files,
        } = self;
        if files.is_empty() {
            return Ok(None);
        }
        // RTA embeds arguments in the script for `sh -c`. Appending paths to
        // the resulting Command would pass them to the shell itself.
        let command = resolve_rta_command(app, || {
            args.iter()
                .cloned()
                .chain(files.iter().map(String::from))
                .collect()
        })?;
        Ok(command.map(|command| ToolCall {
            operation,
            stack: Some(stack),
            name,
            command,
            files: Some(files),
        }))
    }
}

/// Provides the RTA command to run the given RTA App.
/// Installs the app if needed.
pub(crate) fn get_rta_command(args: &GetRTACmdArgs<'_>) -> Result<Option<Command>> {
    resolve_rta_command(args.app, || args.args.clone())
}

fn resolve_rta_command(
    app: &dyn AppDefinition,
    app_args: impl Fn() -> Vec<String>,
) -> Result<Option<Command>> {
    // Apps like gherkin-lint need to install multiple apps to run (first Node, then gherkin-lint).
    // So we keep trying in a loop until either the command is available,
    // or we get stuck needing the same app installed again after having already installed it.
    // TODO: make this a global variable and inject instead of re-creating on every call
    let apps = rta::applications::all();
    let mut added = Vec::new();
    loop {
        let cmd_result = rta::get_cmd(rta::GetCmdArgs {
            app,
            app_args: app_args(),
            version: None,
            apps: &apps,
            from_source: false,
            include_apps: vec![],
            optional: true,
            verbose: false,
        });
        match cmd_result {
            Ok(cmd) => return Ok(cmd),
            Err(err) => match &err {
                rta::error::UserError::RunRequestMissingVersion { app }
                | rta::error::UserError::MissingRuntime {
                    runtime: app,
                    needed_by: _,
                    script: _,
                    searched_dirs: _,
                }
                | rta::error::UserError::NoVersionsFound { app } => {
                    if added.contains(app) {
                        // We have tried to install this missing app before,
                        // and it didn't work.
                        // Now we know it cannot be installed on this platform.
                        return Err(UserError::Rta { err });
                    }
                    let add_args = rta::commands::AddArgs {
                        app_name: app.to_owned(),
                        verbose: true,
                    };
                    if let Err(err) = rta::commands::add(add_args, &apps) {
                        return Err(UserError::Rta { err });
                    }
                    added.push(app.to_owned());
                }
                _ => return Err(UserError::Rta { err }),
            },
        }
    }
}

pub struct GetRTACmdArgs<'a> {
    app: &'a dyn AppDefinition,
    args: Vec<String>,
}
