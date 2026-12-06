use super::{LoadFilesInScopeArgs, load_files_in_scope, reload_files_in_scope};
use crate::apps::delete_empty_folders;
use crate::apps::delete_empty_folders::DeleteEmptyFolders;
use crate::apps::keep_sorted;
use crate::cli::input::{RunArgsWithScope, ShowExt};
use crate::cli::output::print_metadata;
use crate::config::{Application, Config, ToolDefinition};
use crate::domain::{FilesToFix, Fixes, Operation, Result, StackType};
use crate::git::Repo;
use crate::subshell::{self, ToolCall};
use ahash::AHashMap;
use nonempty::NonEmpty;
use std::process::ExitCode;

pub fn fix(RunArgsWithScope { run, scope }: RunArgsWithScope) -> Result<ExitCode> {
    // step 1: load the config
    let config = Config::load()?;
    let ignores = config.ignores()?;
    let show = run.show.unwrap_or(conc::Show::Names);
    let sequential = run.sequential;

    // step 2: determine the files to fix
    let repo = Repo::load();
    let files_in_scope = load_files_in_scope(LoadFilesInScopeArgs {
        scope_flag: scope,
        default_scope: None,
        repo: repo.as_ref(),
        ignores: &ignores,
    });
    let files_to_fix = FilesToFix::from_files(&files_in_scope, &ignores);

    // step 3: discover the fixes to run
    let first = FirstFixes::determine(&config, &files_to_fix)?;
    let main = main_fixes(&config, &files_to_fix)?;
    if show.display_metadata() {
        let tool_calls = || first.tool_calls().chain(main.values().flatten());
        print_metadata(files_to_fix.stacks(), tool_calls());
        eprintln!("running {} tasks", tool_calls().count());
    }

    // step 4: run the global fixes and the custom fixes that go before the built-in stack-specific fixes
    let changes_files = first.changes_files();
    let exit_code = first.run(sequential, show);
    if exit_code != ExitCode::SUCCESS {
        return Ok(exit_code);
    }

    // step 5: the custom fixes might have changed additional files --> fix them too
    let main = if changes_files {
        let files_in_scope = reload_files_in_scope(files_in_scope, repo.as_ref(), &ignores);
        let files_to_fix = FilesToFix::from_files(&files_in_scope, &ignores);
        main_fixes(&config, &files_to_fix)?
    } else {
        main
    };

    // step 6: run the remaining stack-specific fixes
    let exit_code = subshell::run(subshell::RunArgs {
        sequences: main.into_values().filter_map(NonEmpty::from_vec).collect(),
        error_on_output: false,
        sequential,
        show,
        stderr_to_stdout: true,
    });
    Ok(exit_code)
}

/// the fixes that run before Trident determines the files that the remaining fixes process
///
/// These fixes include custom fixes, which can change files that aren't in scope yet.
pub(crate) struct FirstFixes {
    /// fixes that affect all files
    global: Vec<ToolCall>,

    /// the custom fixes that run before the built-in fixes of each stack
    before: AHashMap<StackType, Vec<ToolCall>>,

    /// whether these fixes include custom fixes, which might change additional files
    changes_files: bool,
}

impl FirstFixes {
    /// provides the first fixes to run for the given files
    pub(crate) fn determine(config: &Config, files_to_fix: &FilesToFix) -> Result<FirstFixes> {
        let global = global_fixes(config)?;
        let before = before_fixes(config, files_to_fix);
        let changes_files = has_custom_global_fixes(config) || !before.is_empty();
        Ok(FirstFixes {
            global,
            before,
            changes_files,
        })
    }

    /// indicates whether running these fixes might change files that aren't in scope yet,
    /// so that the files in scope need to be determined again afterwards
    pub(crate) fn changes_files(&self) -> bool {
        self.changes_files
    }

    /// provides all tool calls of these fixes
    pub(crate) fn tool_calls(&self) -> impl Iterator<Item = &ToolCall> {
        self.global.iter().chain(self.before.values().flatten())
    }

    /// runs the global fixes and then the "before" fixes of all stacks
    pub(crate) fn run(self, sequential: bool, show: conc::Show) -> ExitCode {
        let error_on_output = false;
        let stderr_to_stdout = true;
        if let Some(global) = NonEmpty::from_vec(self.global) {
            let exit_code = subshell::run(subshell::RunArgs {
                sequences: vec![global],
                error_on_output,
                sequential,
                stderr_to_stdout,
                show,
            });
            if exit_code != ExitCode::SUCCESS {
                return exit_code;
            }
        }
        let before: Vec<NonEmpty<ToolCall>> = self
            .before
            .into_values()
            .filter_map(NonEmpty::from_vec)
            .collect();
        if before.is_empty() {
            return ExitCode::SUCCESS;
        }
        subshell::run(subshell::RunArgs {
            sequences: before,
            error_on_output,
            sequential,
            stderr_to_stdout,
            show,
        })
    }
}

/// provides all fixes to run for the given files, with the stack-specific ones in the order to run them
pub fn determine_fixes(config: &Config, files_to_fix: &FilesToFix) -> Result<Fixes> {
    let global = global_fixes(config)?;
    let mut stacks_executables = before_fixes(config, files_to_fix);
    for (stack_type, main_fixes) in main_fixes(config, files_to_fix)? {
        stacks_executables
            .entry(stack_type)
            .or_default()
            .extend(main_fixes);
    }
    let mut stack_specific = AHashMap::new();
    for (stack_type, stack_executables) in stacks_executables {
        if let Some(stack_sequence) = NonEmpty::from_vec(stack_executables) {
            stack_specific.insert(stack_type, stack_sequence);
        }
    }
    Ok(Fixes {
        global: NonEmpty::from_vec(global),
        stack_specific,
    })
}

/// provides the fixes that affect all files
fn global_fixes(config: &Config) -> Result<Vec<ToolCall>> {
    let mut global = Vec::new();
    if config.operation_enabled(&DeleteEmptyFolders {}, Operation::Fix)
        && let Some(delete_empty_folders) = delete_empty_folders::format_command()?
    {
        global.push(delete_empty_folders);
    }
    if let Some(custom_fixes) = &config.global_fix {
        add_custom_fixes(custom_fixes, &mut global);
    }
    Ok(global)
}

/// indicates whether the config file defines global fixes
fn has_custom_global_fixes(config: &Config) -> bool {
    config
        .global_fix
        .as_ref()
        .is_some_and(|fixes| !fixes.is_empty())
}

/// provides the custom fixes that run before the built-in fixes of each stack to fix
///
/// These fixes can change files that aren't in scope yet.
/// That's why they run before Trident determines the files that the built-in fixes process.
fn before_fixes(config: &Config, files_to_fix: &FilesToFix) -> AHashMap<StackType, Vec<ToolCall>> {
    let mut result = AHashMap::new();
    for stack_to_fix in files_to_fix.stacks() {
        let stack_type = stack_to_fix.stack.stack_type();
        let Some(additions) = config
            .stack_config(stack_type)
            .and_then(|stack_config| stack_config.fix.as_ref())
            .and_then(|stack_fixes| stack_fixes.before.as_ref())
        else {
            continue;
        };
        if additions.is_empty() {
            continue;
        }
        result.insert(
            stack_type,
            additions
                .iter()
                .map(|tool_def| tool_def.to_call(Operation::Fix, Some(stack_type)))
                .collect(),
        );
    }
    result
}

/// provides the fixes for each stack to fix that run after the "before" fixes:
/// sorting, the built-in or replacement fixes, and the "after" fixes
pub(crate) fn main_fixes(
    config: &Config,
    files_to_fix: &FilesToFix,
) -> Result<AHashMap<StackType, Vec<ToolCall>>> {
    // determine the sort calls for all stacks at once because this scans the entire workspace
    let mut sort_calls = determine_sort_calls(config, files_to_fix)?;
    let mut stacks_executables: AHashMap<StackType, Vec<ToolCall>> = AHashMap::new();
    for stack_to_fix in files_to_fix.stacks() {
        let stack_type = stack_to_fix.stack.stack_type();
        if !config.stack_enabled(stack_type) {
            continue;
        }
        let stack_config = config.stack_config(stack_type);
        let stack_executables = stacks_executables.entry(stack_type).or_default();
        let stack_fixes = stack_config.and_then(|stack_config| stack_config.fix.as_ref());
        // schedule keep-sorted before the formatters because sorting can leave files unformatted
        stack_executables.extend(sort_calls.remove(&stack_type));
        // schedule either the override fixes or the default fixes
        if let Some(overrides) = stack_fixes.and_then(|sf| sf.replace.as_ref()) {
            stack_executables.extend(
                overrides
                    .iter()
                    .map(|tool_def| tool_def.to_call(Operation::Fix, Some(stack_type))),
            );
        } else {
            for default_fix in stack_to_fix.stack.fixes() {
                if config.operation_enabled(default_fix.as_ref(), Operation::Fix)
                    && default_fix.enabled_when().enabled_on_disk()
                {
                    stack_executables.extend(default_fix.fix_commands(stack_to_fix, config)?);
                }
            }
        }
        // schedule the after fixes
        if let Some(additions) = stack_fixes.and_then(|stack_fixes| stack_fixes.after.as_ref()) {
            stack_executables.extend(
                additions
                    .iter()
                    .map(|tool_def| tool_def.to_call(Operation::Fix, Some(stack_type))),
            );
        }
    }
    Ok(stacks_executables)
}

/// provides the keep-sorted call for each stack that contains files to sort
fn determine_sort_calls(
    config: &Config,
    files_to_fix: &FilesToFix,
) -> Result<AHashMap<StackType, ToolCall>> {
    if files_to_fix.stacks().is_empty() {
        return Ok(AHashMap::new());
    }
    let Some(keep_sorted_config) = config.keep_sorted() else {
        return Ok(AHashMap::new());
    };
    let fix_op = keep_sorted_config.operation(Operation::Fix);
    if !keep_sorted_config.enabled() || !fix_op.is_none_or(Application::enabled) {
        return Ok(AHashMap::new());
    }
    let mut keep_sorted_ignores = keep_sorted_config.ignore_files().to_vec();
    if let Some(op_config) = fix_op {
        keep_sorted_ignores.extend_from_slice(op_config.ignore_files());
    }
    let sort_calls = keep_sorted::fix_commands(keep_sorted::FixCommandsArgs {
        files_to_fix,
        global_ignores: config.ignore_files.as_ref(),
        keep_sorted_ignores: &keep_sorted_ignores,
    })?;
    Ok(sort_calls.into_iter().collect())
}

/// adds the custom fixes defined in the config file to the global fix collection
fn add_custom_fixes(custom_fixes: &[ToolDefinition], global: &mut Vec<ToolCall>) {
    for fix in custom_fixes {
        global.push(ToolCall {
            operation: Operation::Fix,
            stack: None,
            name: fix.name.clone().unwrap_or_else(|| fix.command.clone()),
            command: conc::shell_command(&fix.command),
        });
    }
}

#[cfg(test)]
mod tests {
    use super::add_custom_fixes;
    use crate::config::ToolDefinition;
    use crate::subshell::ToolCall;
    use big_s::S;

    fn executable_names(tool_calls: &[ToolCall]) -> Vec<&str> {
        tool_calls
            .iter()
            .map(|tool_call| tool_call.name.as_str())
            .collect()
    }

    #[test]
    fn custom_fixes_go_global() {
        let mut global = Vec::new();
        add_custom_fixes(
            &[
                ToolDefinition {
                    name: Some(S("global fix")),
                    command: S("echo global"),
                },
                ToolDefinition {
                    name: None,
                    command: S("echo unnamed"),
                },
            ],
            &mut global,
        );
        pretty::assert_eq!(
            executable_names(&global),
            vec!["global fix", "echo unnamed"]
        );
    }
}
