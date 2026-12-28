use super::{LoadFilesInScopeArgs, load_files_in_scope, load_stacks_to_test, to_shell_sequence};
use crate::cli::input::{RunArgsWithTestAndScope, ShowExt};
use crate::config::{Config, DefaultTests};
use crate::domain::Result;
use crate::git::Repo;
use crate::subshell;
use std::process::ExitCode;

pub fn test(
    RunArgsWithTestAndScope { run, scope, test }: RunArgsWithTestAndScope,
) -> Result<ExitCode> {
    let config = Config::load()?;
    let ignores = config.ignores()?;
    let show = run.show.unwrap_or(conc::Show::Names);
    let tests = config.test_sequences(
        &test,
        |commands| commands.test.as_ref(),
        DefaultTests::All,
        || {
            // only the stack tests need Git
            let repo = Repo::load();
            let scope_args = LoadFilesInScopeArgs {
                scope_flag: scope,
                default_scope: None,
                repo: repo.as_ref(),
                ignores: &ignores,
            };
            let files_in_scope = load_files_in_scope(scope_args);
            load_stacks_to_test(scope_args, &files_in_scope)
        },
    )?;
    let tests: Vec<_> = tests.into_iter().filter_map(to_shell_sequence).collect();
    if show.display_metadata() {
        eprintln!("running {} tasks", tests.len());
    }
    if tests.is_empty() {
        return Ok(ExitCode::SUCCESS);
    }
    let exit_code = subshell::run(subshell::RunArgs {
        sequences: tests,
        error_on_output: false,
        sequential: run.sequential,
        show,
        stderr_to_stdout: true,
    });
    Ok(exit_code)
}
