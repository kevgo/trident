use crate::apps::{GetRTACmdArgs, get_rta_command, ripgrep};
use crate::domain::{File, FilesVec, Operation};
use crate::domain::{FilesToFix, Result, StackType};
use crate::subshell::ToolCallFromApp;
use ahash::AHashMap;
use big_s::S;

const MARKER: &str = "keep-sorted end";

/// provides one `Executable` per `StackType`
/// that sorts the files to fix of that stack
/// that contain a "keep-sorted end" marker.
pub fn fix_commands(
    FixCommandsArgs {
        files_to_fix,
        global_ignores,
        keep_sorted_ignores,
    }: FixCommandsArgs,
) -> Result<Vec<(StackType, ToolCallFromApp)>> {
    // step 2: find all files that contain the "keep-sorted end" marker
    let mut ignores = vec![];
    if let Some(global_ignores) = global_ignores {
        ignores.extend(global_ignores.iter().cloned());
    }
    ignores.extend_from_slice(keep_sorted_ignores);
    let matches = ripgrep::files_with_matches(MARKER, &ignores)?;
    if matches.is_empty() {
        return Ok(vec![]);
    }

    // step 3: keep only marker-bearing files that are in the files to fix
    let mut grouped: AHashMap<StackType, Vec<File>> = AHashMap::new();
    for found in matches {
        if let Some(stack_type) = files_to_fix.stacks().stack_type_for_file(&found) {
            grouped.entry(stack_type).or_default().push(found);
        }
    }

    // step 4: create the executables that run keep-sorted for each stack
    let mut result = Vec::with_capacity(grouped.len());
    for (stack_type, mut files) in grouped {
        files.sort_unstable();
        let command = get_rta_command(&GetRTACmdArgs {
            app: &rta::applications::KeepSorted {},
            args: vec![],
        })?;
        if let Some(command) = command {
            let tool_call = ToolCallFromApp {
                operation: Operation::Fix,
                stack: Some(stack_type),
                name: S("keep-sorted"),
                command,
                files: Some(FilesVec::from(files)),
            };
            result.push((stack_type, tool_call));
        }
    }
    Ok(result)
}

pub struct FixCommandsArgs<'a> {
    pub files_to_fix: &'a FilesToFix,
    pub global_ignores: Option<&'a Vec<String>>,
    pub keep_sorted_ignores: &'a [String],
}
