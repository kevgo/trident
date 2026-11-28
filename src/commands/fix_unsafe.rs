use super::{DiscoverStacksArgs, discover_stacks};
use crate::cli::input::{RunArgsWithScope, ShowExt};
use crate::cli::output::print_metadata;
use crate::config::Config;
use crate::domain::{DetectedStacks, Operation, Result, StackType};
use crate::git::Repo;
use crate::subshell::{self, ToolCall};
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

    // step 2: discover the stacks
    let repo = Repo::load();
    let stacks = discover_stacks(DiscoverStacksArgs {
        scope_flag: scope,
        default_scope: None,
        repo: repo.as_ref(),
        ignores: &ignores,
    });
    if show.display_metadata() {
        print_metadata(&stacks);
    }

    // step 3: discover the unsafe fixes to run
    let unsafe_fixes = determine_unsafe_fixes(&stacks, &config)?;
    if show.display_metadata() {
        print_metadata(&stacks, unsafe_fixes.iter().flatten());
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
    stacks: &DetectedStacks,
    config: &Config,
) -> Result<Vec<NonEmpty<ToolCall>>> {
    let mut stacks_executables: AHashMap<StackType, Vec<ToolCall>> = AHashMap::new();
    for stack in stacks.with_changed_files() {
        let stack_executables = stacks_executables
            .entry(stack.stack.stack_type())
            .or_default();
        for fix in stack.stack.fixes() {
            if config.operation_enabled(fix.as_ref(), Operation::FixUnsafe)
                && stacks.stack_enabled(&fix.enabled_when())
            {
                stack_executables.extend(fix.unsafe_fix_commands(stack, config)?);
            }
        }
    }
    Ok(stacks_executables
        .into_values()
        .filter_map(NonEmpty::from_vec)
        .collect())
}
