use super::{LoadFilesInScopeArgs, load_files_in_scope, to_shell_sequence};
use crate::cli::input::{RunArgsWithScope, ShowExt};
use crate::cli::output::print_metadata;
use crate::config::Config;
use crate::domain::{FilesToFix, Operation, Result, StackType};
use crate::git::Repo;
use crate::subshell::{self, ToolCallForShell, ToolCallFromApp};
use ahash::AHashMap;
use nonempty::NonEmpty;
use std::process::ExitCode;

pub fn fix_unsafe(RunArgsWithScope { run, scope }: RunArgsWithScope) -> Result<ExitCode> {
    // step 1: load the config
    let config = Config::load()?;
    let ignores = config.ignores()?;
    let error_on_output = false;
    let sequential = run.sequential;
    let stderr_to_stdout = true;
    let show = run.show.unwrap_or(conc::Show::Names);

    // step 2: determine the files to fix
    let repo = Repo::load();
    let files_in_scope = load_files_in_scope(LoadFilesInScopeArgs {
        scope_flag: scope,
        default_scope: None,
        repo: repo.as_ref(),
        ignores: &ignores,
    });
    let files_to_fix = FilesToFix::from_files(&files_in_scope, &ignores);

    // step 3: discover the unsafe fixes to run
    let unsafe_fixes = determine_unsafe_fixes(&files_to_fix, &config)?;
    if show.display_metadata() {
        print_metadata(files_to_fix.stacks(), unsafe_fixes.iter().flatten());
        eprintln!("running {} tasks", unsafe_fixes.len());
    }

    // step 4: run the fixes
    let exit_code = subshell::run(subshell::RunArgs {
        sequences: unsafe_fixes,
        error_on_output,
        sequential,
        show,
        stderr_to_stdout,
    });
    Ok(exit_code)
}

pub fn determine_unsafe_fixes(
    files_to_fix: &FilesToFix,
    config: &Config,
) -> Result<Vec<NonEmpty<ToolCallForShell>>> {
    let stacks_to_fix = files_to_fix.stacks();
    let mut stacks_executables: AHashMap<StackType, Vec<ToolCallFromApp>> = AHashMap::new();
    for stack_to_fix in stacks_to_fix {
        let stack_type = stack_to_fix.stack.stack_type();
        if !config.stack_enabled(stack_type) {
            continue;
        }
        let stack_executables = stacks_executables.entry(stack_type).or_default();
        for fix in stack_to_fix.stack.fixes() {
            if config.operation_enabled(fix.as_ref(), Operation::FixUnsafe)
                && stacks_to_fix.stack_enabled(&fix.enabled_when())
            {
                stack_executables.extend(fix.unsafe_fix_commands(stack_to_fix, config)?);
            }
        }
    }
    Ok(stacks_executables
        .into_values()
        .filter_map(to_shell_sequence)
        .collect())
}
