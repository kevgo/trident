use super::{LoadFilesInScopeArgs, lint, load_files_in_scope};
use crate::cli::input::{CLIScope, RunArgs, ScopeFlag, ShowExt};
use crate::cli::output::print_metadata;
use crate::config::Config;
use crate::domain::{FilesToLint, Result};
use crate::{git, subshell};
use std::process::ExitCode;

pub fn post_edit(RunArgs { sequential, show }: RunArgs) -> Result<ExitCode> {
    // step 1: load the config
    let config = Config::load()?;
    let ignores = config.ignores()?;
    let git_repo = git::Repo::load();
    let show = show.unwrap_or(conc::Show::Failed);
    let error_on_output = false;
    let stderr_to_stdout = true;

    // step 2: determine the files to lint
    let files_in_scope = load_files_in_scope(LoadFilesInScopeArgs {
        scope_flag: ScopeFlag { scope: None },
        default_scope: Some(CLIScope::Uncommitted),
        repo: git_repo.as_ref(),
        ignores: &ignores,
    });
    let files_to_lint = FilesToLint::from_files(&files_in_scope, &ignores);

    // step 3: discover the lints to run
    let lints = lint::determine_lints(&config, &files_to_lint, git_repo.as_ref())?;
    if show.display_metadata() {
        print_metadata(files_to_lint.stacks(), lints.tool_calls());
        eprintln!("running {} tasks", lints.len());
    }

    // step 4: run the lints
    if lints.is_empty() {
        return Ok(ExitCode::SUCCESS);
    }
    let exit_code = subshell::run(subshell::RunArgs {
        sequences: lints.into_sequences(),
        error_on_output,
        sequential,
        show,
        stderr_to_stdout,
    });
    Ok(exit_code)
}
