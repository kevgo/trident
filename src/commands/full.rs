use super::pitstop::{self, RunTasksArgs};
use super::{LoadFilesInScopeArgs, load_files_in_scope, load_stacks_to_test};
use crate::cli::input::{CLIScope, RunArgsWithTest, ScopeFlag};
use crate::config::{Config, DefaultTests};
use crate::domain::{FilesToFix, FilesToLint, Result};
use crate::git::Repo;
use std::process::ExitCode;

pub fn full(RunArgsWithTest { run, test }: RunArgsWithTest) -> Result<ExitCode> {
    let config = Config::load()?;
    let ignores = config.ignores()?;
    let repo = Repo::load();
    let scope_args = LoadFilesInScopeArgs {
        scope_flag: ScopeFlag { scope: None },
        default_scope: Some(CLIScope::All),
        repo: repo.as_ref(),
        ignores: &ignores,
    };
    let files_in_scope = load_files_in_scope(scope_args);
    let files_to_fix = FilesToFix::from_files(&files_in_scope, &ignores);
    let files_to_lint = FilesToLint::from_files(&files_in_scope, &ignores);
    let tests = config.test_sequences(
        &test,
        |commands| commands.full.as_ref(),
        DefaultTests::All,
        || load_stacks_to_test(scope_args, &files_in_scope),
    )?;
    pitstop::run_tasks(RunTasksArgs {
        run: &run,
        config: &config,
        files_to_fix: &files_to_fix,
        files_to_lint: &files_to_lint,
        repo: repo.as_ref(),
        tests,
    })
}
