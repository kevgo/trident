use super::pitstop::{RunTasksArgs, run_tasks};
use super::{LoadFilesInScopeArgs, load_files_in_scope, load_stacks_to_test};
use crate::cli::input::{CLIScope, RunArgsWithTestAndScope};
use crate::config::{Config, DefaultTests};
use crate::domain::{FilesToFix, FilesToLint, Result, UserError};
use crate::git::Repo;
use std::process::ExitCode;

pub fn ci(
    RunArgsWithTestAndScope { run, scope, test }: RunArgsWithTestAndScope,
) -> Result<ExitCode> {
    let repo = Repo::load();
    let before_diff = repo.as_ref().and_then(|repo| repo.diff().ok());

    let config = Config::load()?;
    let ignores = config.ignores()?;
    let scope_args = LoadFilesInScopeArgs {
        scope_flag: scope,
        default_scope: Some(CLIScope::All),
        repo: repo.as_ref(),
        ignores: &ignores,
    };
    let files_in_scope = load_files_in_scope(scope_args);
    let files_to_fix = FilesToFix::from_files(&files_in_scope, &ignores);
    let files_to_lint = FilesToLint::from_files(&files_in_scope, &ignores);
    let args_show = run.with_default_show(conc::Show::Output);
    let tests = config.test_sequences(
        &test,
        |commands| commands.ci.as_ref(),
        DefaultTests::All,
        || load_stacks_to_test(scope_args, &files_in_scope),
    )?;
    let exit_code = run_tasks(RunTasksArgs {
        run: &args_show,
        config: &config,
        files_to_fix: &files_to_fix,
        files_to_lint: &files_to_lint,
        repo: repo.as_ref(),
        tests,
    })?;
    if exit_code != ExitCode::SUCCESS {
        return Ok(exit_code);
    }

    let after_diff = repo.as_ref().and_then(|repo| repo.diff().ok());
    if let Some(before_diff) = before_diff
        && let Some(after_diff) = after_diff
        && before_diff != after_diff
    {
        return Err(UserError::CiUnformatted { diff: after_diff });
    }

    Ok(exit_code)
}
