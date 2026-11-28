use super::pitstop::{self, RunTasksArgs};
use crate::cli::input::RunArgsWithTest;
use crate::config::{Config, DefaultTests, to_sequences};
use crate::domain::{FilesInScope, FilesInWorkspace, FilesToFix, FilesToLint, Operation, Result};
use crate::git::Repo;
use std::process::ExitCode;

pub fn full(RunArgsWithTest { run, test }: RunArgsWithTest) -> Result<ExitCode> {
    let config = Config::load()?;
    let ignores = config.ignores()?;
    let repo = Repo::load();
    let files_in_scope = FilesInScope::All(FilesInWorkspace::load(&ignores));
    let files_to_fix = FilesToFix::from_files(&files_in_scope, &ignores);
    let files_to_lint = FilesToLint::from_files(&files_in_scope, &ignores);
    let tests = to_sequences(
        config.tests_for(&test, |commands| commands.full.as_ref(), DefaultTests::All)?,
        Operation::Test,
        None,
    );
    pitstop::run_tasks(RunTasksArgs {
        run: &run,
        config: &config,
        files_to_fix: &files_to_fix,
        files_to_lint: &files_to_lint,
        repo: repo.as_ref(),
        tests,
    })
}
