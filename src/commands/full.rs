use super::discover_stacks;
use super::pitstop::run_tasks;
use crate::cli::input::{RunArgsWithTest, Scope};
use crate::config::{Config, DefaultTests};
use crate::domain::Result;
use crate::git::Repo;
use crate::stacks;
use std::process::ExitCode;

pub fn full(RunArgsWithTest { run, test }: RunArgsWithTest) -> Result<ExitCode> {
    let config = Config::load()?;
    let ignores = config.ignores()?;
    let repo = Repo::load();
    let stacks = stacks::discover_all(&ignores);
    let tests = to_sequences(
        config.tests_for(&test, |commands| commands.full.as_ref(), DefaultTests::All)?,
        Operation::Test,
        None,
    );
    run_tasks(&run, &config, stacks, &ignores, repo.as_ref(), tests)
}
