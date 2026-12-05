use crate::cli::input::{RunArgs, RunArgsWithTestAndScope, ShowExt};
use crate::cli::output::print_metadata;
use crate::commands::fix::FirstFixes;
use crate::commands::lint::Lints;
use crate::commands::{
    LoadFilesInScopeArgs, fix, lint, load_files_in_scope, load_stacks_to_test,
    reload_files_in_scope,
};
use crate::config::{Config, DefaultTests};
use crate::domain::{FilesInScope, FilesToFix, FilesToLint, Ignores, Result, StackType};
use crate::git::Repo;
use crate::subshell::{self, ToolCall};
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
    let tests = config.test_sequences(
        &test,
        |commands| commands.pitstop.as_ref(),
        DefaultTests::None,
        || load_stacks_to_test(scope_args, &files_in_scope),
    )?;
    run_tasks(RunTasksArgs {
        run: &run,
        config: &config,
        files_in_scope,
        ignores: &ignores,
        repo: repo.as_ref(),
        tests,
    })
}

/// arguments for [`run_tasks`]
pub(crate) struct RunTasksArgs<'a> {
    pub(crate) run: &'a RunArgs,
    pub(crate) config: &'a Config,

    /// the files to fix and lint
    pub(crate) files_in_scope: FilesInScope,

    /// the files to ignore
    pub(crate) ignores: &'a Ignores,

    pub(crate) repo: Option<&'a Repo>,

    /// global and stack-specific tests to run together with the global lints
    pub(crate) tests: Vec<NonEmpty<ToolCall>>,
}

/// runs global and "before" fixes, then the other stack-specific fixes and lints, then global lints and tests
///
/// The "before" fixes might change additional files.
/// The remaining fixes and lints therefore process the files in scope after the "before" fixes ran.
/// The tests run after all fixes and stack-specific lints have passed,
/// because they can read files of any stack.
pub(crate) fn run_tasks(
    RunTasksArgs {
        run,
        config,
        files_in_scope,
        ignores,
        repo,
        tests,
    }: RunTasksArgs,
) -> Result<ExitCode> {
    let show = run.show.unwrap_or(conc::Show::Names);
    let error_on_output = false;
    let sequential = run.sequential;
    let stderr_to_stdout = true;

    // step 1: discover the runnables
    let files_to_fix = FilesToFix::from_files(&files_in_scope, ignores);
    let files_to_lint = FilesToLint::from_files(&files_in_scope, ignores);
    let first_fixes = FirstFixes::determine(config, &files_to_fix)?;
    let main_fixes = fix::main_fixes(config, &files_to_fix)?;
    let lints = lint::determine_lints(config, &files_to_lint, repo)?;
    if show.display_metadata() {
        let tool_calls = || {
            first_fixes
                .tool_calls()
                .chain(main_fixes.values().flatten())
                .chain(lints.tool_calls())
                .chain(tests.iter().flatten())
        };
        // the files to lint include the files to fix
        print_metadata(files_to_lint.stacks(), tool_calls());
        eprintln!("running {} tasks", tool_calls().count());
    }

    // step 2: run the global fixes and the "before" fixes by themselves first
    let changes_files = first_fixes.changes_files();
    let exit_code = first_fixes.run(sequential, show);
    if exit_code != ExitCode::SUCCESS {
        return Ok(exit_code);
    }

    // step 3: the custom fixes might have changed additional files --> fix and lint them too
    let (main_fixes, mut lints) = if changes_files {
        let files_in_scope = reload_files_in_scope(files_in_scope, repo, ignores);
        let files_to_fix = FilesToFix::from_files(&files_in_scope, ignores);
        let files_to_lint = FilesToLint::from_files(&files_in_scope, ignores);
        (
            fix::main_fixes(config, &files_to_fix)?,
            lint::determine_lints(config, &files_to_lint, repo)?,
        )
    } else {
        (main_fixes, lints)
    };
    lints.global.extend(tests);

    // step 4: run concurrent sequences of stack-specific fixes and lints
    let mut stack_executables: AHashMap<StackType, Vec<ToolCall>> = main_fixes;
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

    // step 5: run the global lints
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
