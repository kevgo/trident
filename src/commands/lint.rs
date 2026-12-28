use super::{LoadFilesInScopeArgs, load_files_in_scope};
use crate::apps::git_diff_check;
use crate::apps::git_diff_check::GitDiffCheck;
use crate::cli::input::{RunArgsWithScope, ShowExt};
use crate::cli::output::print_metadata;
use crate::config::Config;
use crate::domain::{FilesToLint, Operation, Result, StackType};
use crate::subshell::{ToolCall, ToolCallForShell};
use crate::{git, subshell};
use ahash::AHashMap;
use nonempty::NonEmpty;
use std::process::ExitCode;

pub fn lint(RunArgsWithScope { run, scope }: RunArgsWithScope) -> Result<ExitCode> {
    // step 1: load the config
    let config = Config::load()?;
    let ignores = config.ignores()?;
    let show = run.show.unwrap_or(conc::Show::Names);
    let error_on_output = false;
    let sequential = run.sequential;
    let stderr_to_stdout = true;
    let repo = git::Repo::load();

    // step 2: determine the files to lint
    let files_in_scope = load_files_in_scope(LoadFilesInScopeArgs {
        scope_flag: scope,
        default_scope: None,
        repo: repo.as_ref(),
        ignores: &ignores,
    });
    let files_to_lint = FilesToLint::from_files(&files_in_scope, &ignores);

    // step 3: discover the lints to run
    let lints = determine_lints(&config, &files_to_lint, repo.as_ref())?;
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

pub fn determine_lints(
    config: &Config,
    files_to_lint: &FilesToLint,
    git_repo: Option<&git::Repo>,
) -> Result<Lints> {
    // determine the lints for the stacks
    let mut stack_specific: AHashMap<StackType, Vec<ToolCall>> = AHashMap::new();
    for stack_to_lint in files_to_lint.stacks() {
        let stack_type = stack_to_lint.stack.stack_type();
        if !config.stack_enabled(stack_type) {
            continue;
        }
        let stack_config = config.stack_config(stack_type);
        let stack_executables = stack_specific.entry(stack_type).or_default();
        // schedule either the override lints or the default lints
        let stack_lints = stack_config.and_then(|sc| sc.lint.as_ref());
        if let Some(overrides) = stack_lints.and_then(|lint| lint.replace.as_ref()) {
            stack_executables.extend(
                overrides
                    .iter()
                    .map(|tool| tool.to_call(Operation::Lint, Some(stack_type))),
            );
        } else {
            for default_lint in stack_to_lint.stack.lints() {
                if config.operation_enabled(default_lint.as_ref(), Operation::Lint)
                    && default_lint.enabled_when().enabled_on_disk()
                    && let executables = default_lint.lint_commands(stack_to_lint, config)?
                {
                    stack_executables.extend(executables);
                }
            }
        }
        if let Some(additions) = stack_lints.and_then(|lint| lint.add.as_ref()) {
            stack_executables.extend(
                additions
                    .iter()
                    .map(|tool_def| tool_def.to_call(Operation::Lint, Some(stack_type))),
            );
        }
    }

    // determine the runnables for the custom lints
    let mut global = Vec::new();
    if let Some(custom_lints) = &config.global_lint {
        global.extend(
            custom_lints
                .iter()
                .map(|tool| tool.to_call(Operation::Lint, None)),
        );
    }

    // determine the Git lint
    if config.operation_enabled(&GitDiffCheck {}, Operation::Lint)
        && let Some(repo) = git_repo
    {
        global.push(git_diff_check::lint_command(repo));
    }

    Ok(Lints {
        global: global
            .into_iter()
            .filter_map(ToolCall::to_tool_call_for_shell)
            .map(NonEmpty::new)
            .collect(),
        stack_specific: stack_specific
            .into_iter()
            .map(|(stack_type, calls)| {
                let calls = calls
                    .into_iter()
                    .filter_map(ToolCall::to_tool_call_for_shell)
                    .collect();
                (stack_type, calls)
            })
            .collect(),
    })
}

pub struct Lints {
    pub global: Vec<NonEmpty<ToolCallForShell>>,
    pub stack_specific: AHashMap<StackType, Vec<ToolCallForShell>>, // TODO: use NonEmpty<ToolCallForShell> instead of Vec<ToolCallForShell> because a stack must have at least one lint otherwise it wouldn't exist
}

impl Lints {
    pub fn len(&self) -> usize {
        let Lints {
            global,
            stack_specific,
        } = self;
        let global_len = global.iter().fold(0, |acc, sequence| acc + sequence.len());
        let stack_specific_len = stack_specific
            .values()
            .fold(0, |acc, executables| acc + executables.len());
        global_len + stack_specific_len
    }

    /// provides all tool calls in these lints
    pub fn tool_calls(&self) -> impl Iterator<Item = &ToolCallForShell> {
        self.global
            .iter()
            .flatten()
            .chain(self.stack_specific.values().flatten())
    }

    pub fn is_empty(&self) -> bool {
        let Lints {
            global,
            stack_specific,
        } = self;
        global.is_empty() && stack_specific.values().all(Vec::is_empty)
    }

    pub fn into_sequences(self) -> Vec<NonEmpty<ToolCallForShell>> {
        let Lints {
            global,
            stack_specific,
        } = self;
        let mut result = global;
        result.extend(stack_specific.into_values().flatten().map(NonEmpty::new));
        result
    }
}
