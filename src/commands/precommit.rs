use crate::cli::input::{RunArgs, ShowExt};
use crate::cli::output::print_metadata;
use crate::commands::fix::determine_fixes;
use crate::config::Config;
use crate::domain::{FilesToFix, Fixes, Result, UserError, fingerprint};
use crate::{git, subshell};
use std::process::ExitCode;

pub fn precommit(args: RunArgs) -> Result<ExitCode> {
    if let Err(err) = run(args) {
        err.print();
    }
    Ok(ExitCode::SUCCESS)
}

fn run(RunArgs { sequential, show }: RunArgs) -> Result<()> {
    // step 1: load the config
    let config = Config::load()?;
    let ignores = config.ignores()?;
    let repo = git::Repo::load().ok_or(UserError::NoGitRepository)?;
    let show = show.unwrap_or(conc::Show::Names);
    let error_on_output = false;
    let stderr_to_stdout = true;

    // step 2: determine the staged files to fix
    let staged = repo.staged()?;
    if staged.is_empty() {
        return Ok(());
    }
    let staged_changes = FilesToFix::from_changes(&staged.changes(), &ignores);

    // step 3: fingerprint the staged files before running the fixes
    let staged_files = staged.existing_staged();
    let before = fingerprint::scan_files(&staged_files);

    // step 4: discover the fixes to run
    let fixes = determine_fixes(&config, &staged_changes)?;
    if show.display_metadata() {
        print_metadata(staged_changes.stacks(), fixes.tool_calls());
        eprintln!("running {} tasks", fixes.len());
    }
    let Fixes {
        global,
        stack_specific,
    } = fixes;

    // step 5: run the global fixes
    if let Some(global) = global {
        let _exit_code = subshell::run(subshell::RunArgs {
            sequences: vec![global],
            error_on_output,
            sequential,
            stderr_to_stdout,
            show,
        });
    }

    // step 6: run the stack-specific fixes
    let _exit_code = subshell::run(subshell::RunArgs {
        sequences: stack_specific.into_values().collect(),
        error_on_output,
        sequential,
        show,
        stderr_to_stdout,
    });

    // step 7: stage the files whose fixes actually changed their content
    let after = fingerprint::scan_files(&staged_files);
    let changed = fingerprint::changed(&before, &after);
    repo.stage_files(&changed)?;
    Ok(())
}
