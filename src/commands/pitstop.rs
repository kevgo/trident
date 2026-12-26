use crate::cli::input::{RunArgs, RunArgsWithTestAndScope, ShowExt};
use crate::cli::output::print_metadata;
use crate::commands::lint::Lints;
use crate::commands::{
    LoadFilesInScopeArgs, fix, lint, load_files_in_scope, load_stacks_to_test, to_shell_sequence,
};
use crate::config::{Config, DefaultTests};
use crate::domain::{FilesToFix, FilesToLint, Fixes, Result, StackType};
use crate::git::Repo;
use crate::subshell::{self, ToolCallForShell, ToolCallFromApp};
use ahash::AHashMap;
use nonempty::NonEmpty;
use std::process::ExitCode;

pub fn pitstop(
    RunArgsWithTestAndScope { run, scope, test }: RunArgsWithTestAndScope,
) -> Result<ExitCode> {
    let config = Config::load()?;
    let ignores = config.ignores()?;
    let repo = Repo::load();
    let scope_args = LoadFilesInScopeArgs {
        scope_flag: scope,
        default_scope: None,
        repo: repo.as_ref(),
        ignores: &ignores,
    };
    let files_in_scope = load_files_in_scope(scope_args);
    let files_to_fix = FilesToFix::from_files(&files_in_scope, &ignores);
    let files_to_lint = FilesToLint::from_files(&files_in_scope, &ignores);
    let tests = config.test_sequences(
        &test,
        |commands| commands.pitstop.as_ref(),
        DefaultTests::None,
        || load_stacks_to_test(scope_args, &files_in_scope),
    )?;
    run_tasks(RunTasksArgs {
        run: &run,
        config: &config,
        files_to_fix: &files_to_fix,
        files_to_lint: &files_to_lint,
        repo: repo.as_ref(),
        tests,
    })
}

/// arguments for [`run_tasks`]
pub(crate) struct RunTasksArgs<'a> {
    pub(crate) run: &'a RunArgs,
    pub(crate) config: &'a Config,
    pub(crate) files_to_fix: &'a FilesToFix,
    pub(crate) files_to_lint: &'a FilesToLint,
    pub(crate) repo: Option<&'a Repo>,

    /// global and stack-specific tests to run together with the global lints
    pub(crate) tests: Vec<NonEmpty<ToolCallFromApp>>,
}

/// runs global fixes, then stack-specific fixes and lints, then global lints and tests
///
/// The tests run after all fixes and stack-specific lints have passed,
/// because they can read files of any stack.
pub(crate) fn run_tasks(
    RunTasksArgs {
        run,
        config,
        files_to_fix,
        files_to_lint,
        repo,
        tests,
    }: RunTasksArgs,
) -> Result<ExitCode> {
    let show = run.show.unwrap_or(conc::Show::Names);
    let error_on_output = false;
    let sequential = run.sequential;
    let stderr_to_stdout = true;

    // step 1: discover the runnables
    let fixes = fix::determine_fixes(config, files_to_fix)?;
    let mut lints = lint::determine_lints(config, files_to_lint, repo)?;
    lints
        .global
        .extend(tests.into_iter().filter_map(to_shell_sequence));
    if show.display_metadata() {
        // the files to lint include the files to fix
        print_metadata(
            files_to_lint.stacks(),
            fixes.tool_calls().chain(lints.tool_calls()),
        );
        eprintln!("running {} tasks", fixes.len() + lints.len());
    }
    let Fixes {
        global: global_fixes,
        stack_specific: stack_specific_fixes,
    } = fixes;

    // step 2: run the global fixes by themselves first
    if let Some(global_fixes) = global_fixes {
        let exit_code = subshell::run(subshell::RunArgs {
            sequences: vec![global_fixes],
            error_on_output,
            sequential,
            stderr_to_stdout,
            show,
        });
        if exit_code != ExitCode::SUCCESS {
            return Ok(exit_code);
        }
    }

    // step 3: run concurrent sequences of stack-specific fixes and lints
    let mut stack_executables: AHashMap<StackType, Vec<ToolCallForShell>> = AHashMap::new();
    for (stack_type, stack_specific_fixes) in stack_specific_fixes {
        let entry = stack_executables.entry(stack_type).or_default();
        entry.extend(stack_specific_fixes);
    }
    let Lints {
        global: global_lints,
        stack_specific: stack_specific_lints,
    } = lints;
    for (stack_type, stack_type_lints) in stack_specific_lints {
        let entry = stack_executables.entry(stack_type).or_default();
        entry.extend(stack_type_lints);
    }
    let stack_sequences = stack_executables
        .into_values()
        .filter_map(NonEmpty::from_vec)
        .collect();
    let exit_code = subshell::run(subshell::RunArgs {
        sequences: stack_sequences,
        error_on_output,
        sequential,
        show,
        stderr_to_stdout,
    });
    if exit_code != ExitCode::SUCCESS {
        return Ok(exit_code);
    }

    // step 4: run the global lints
    //
    // We need to run them after the stack-specific fixes because
    // some of them, like the global git-diff-check linter,
    // error on whitespace problems and therefore
    // depend on the formatting having been run.
    let exit_code = subshell::run(subshell::RunArgs {
        sequences: global_lints,
        error_on_output,
        sequential,
        show,
        stderr_to_stdout,
    });
    Ok(exit_code)
}
