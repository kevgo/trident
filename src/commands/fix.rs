use super::{LoadFilesInScopeArgs, load_files_in_scope};
use crate::apps::delete_empty_folders;
use crate::apps::delete_empty_folders::DeleteEmptyFolders;
use crate::apps::keep_sorted;
use crate::cli::input::{RunArgsWithScope, ShowExt};
use crate::cli::output::print_metadata;
use crate::config::{Application, Config, ToolDefinition};
use crate::domain::{FilesToFix, Fixes, Operation, Result, StackType};
use crate::git::Repo;
use crate::subshell::{self, ToolCallForShell, ToolCallFromApp};
use ahash::AHashMap;
use nonempty::NonEmpty;
use std::process::ExitCode;

pub fn fix(RunArgsWithScope { run, scope }: RunArgsWithScope) -> Result<ExitCode> {
    // step 1: load the config
    let config = Config::load()?;
    let ignores = config.ignores()?;
    let show = run.show.unwrap_or(conc::Show::Names);
    let error_on_output = false;
    let sequential = run.sequential;
    let stderr_to_stdout = true;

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
    let fixes = determine_fixes(&config, &files_to_fix)?;
    if show.display_metadata() {
        print_metadata(files_to_fix.stacks(), fixes.tool_calls());
        eprintln!("running {} tasks", fixes.len());
    }
    let Fixes {
        global,
        stack_specific,
    } = fixes;

    // step 4: run the global fixes
    if let Some(global) = global {
        let exit_code = subshell::run(subshell::RunArgs {
            sequences: vec![global],
            error_on_output,
            sequential,
            stderr_to_stdout,
            show,
        });
        if exit_code != ExitCode::SUCCESS {
            return Ok(exit_code);
        }
    }

    // step 5: run the stack-specific fixes
    let exit_code = subshell::run(subshell::RunArgs {
        sequences: stack_specific.into_values().collect(),
        error_on_output,
        sequential,
        show,
        stderr_to_stdout,
    });
    Ok(exit_code)
}

pub fn determine_fixes(config: &Config, files_to_fix: &FilesToFix) -> Result<Fixes> {
    let mut global = Vec::new();

    // add delete empty folders fix
    if config.operation_enabled(&DeleteEmptyFolders {}, Operation::Fix)
        && let Some(delete_empty_folders) = delete_empty_folders::format_command()?
    {
        global.push(delete_empty_folders);
    }

    // stack-specific fixes
    // determine the sort calls for all stacks at once because this scans the entire workspace
    let mut sort_calls = determine_sort_calls(config, files_to_fix)?;
    let mut stacks_executables_from_apps: AHashMap<StackType, Vec<ToolCallFromApp>> =
        AHashMap::new();
    for stack_to_fix in files_to_fix.stacks() {
        let stack_type = stack_to_fix.stack.stack_type();
        if !config.stack_enabled(stack_type) {
            continue;
        }
        let stack_config = config.stack_config(stack_type);
        let stack_executables = stacks_executables_from_apps.entry(stack_type).or_default();
        let stack_fixes = stack_config.and_then(|stack_config| stack_config.fix.as_ref());
        // schedule the before fixes
        if let Some(additions) = stack_fixes.and_then(|stack_fixes| stack_fixes.before.as_ref()) {
            stack_executables.extend(
                additions
                    .iter()
                    .map(|tool_def| tool_def.to_call(Operation::Fix, Some(stack_type))),
            );
        }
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

    // global fixes
    if let Some(custom_fixes) = &config.global_fix {
        add_custom_fixes(custom_fixes, &mut global);
    }

    // convert to tool calls for the shell
    let mut stack_specific: AHashMap<StackType, NonEmpty<ToolCallForShell>> = AHashMap::new();
    for (stack_type, tool_calls_from_app) in stacks_executables_from_apps {
        let tool_calls_for_shell = tool_calls_from_app
            .into_iter()
            .map(ToolCallFromApp::to_tool_call_for_shell)
            .flatten()
            .collect();
        if let Some(stack_sequence) = NonEmpty::from_vec(tool_calls_for_shell) {
            stack_specific.insert(stack_type, stack_sequence);
        }
    }
    let global = NonEmpty::from_vec(
        global
            .into_iter()
            .map(ToolCallFromApp::to_tool_call_for_shell)
            .flatten()
            .collect(),
    );

    Ok(Fixes {
        global,
        stack_specific,
    })
}

/// provides the keep-sorted call for each stack that contains files to sort
fn determine_sort_calls(
    config: &Config,
    files_to_fix: &FilesToFix,
) -> Result<AHashMap<StackType, ToolCallFromApp>> {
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
fn add_custom_fixes(custom_fixes: &[ToolDefinition], global: &mut Vec<ToolCallFromApp>) {
    for fix in custom_fixes {
        global.push(ToolCallFromApp {
            operation: Operation::Fix,
            stack: None,
            name: fix.name.clone().unwrap_or_else(|| fix.command.clone()),
            command: conc::shell_command(&fix.command),
            files: None,
        });
    }
}

#[cfg(test)]
mod tests {
    use super::add_custom_fixes;
    use crate::config::ToolDefinition;
    use crate::subshell::ToolCallFromApp;
    use big_s::S;

    fn executable_names(tool_calls: &[ToolCallFromApp]) -> Vec<&str> {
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
