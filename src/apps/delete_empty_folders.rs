use crate::apps::{GetRTACmdArgs, get_rta_command};
use crate::domain::{EnabledWhen, Operation, Result, Tool};
use crate::subshell::ToolCallFromApp;
use big_s::S;
use std::fmt::Display;

pub struct DeleteEmptyFolders;

impl Display for DeleteEmptyFolders {
    fn fmt(&self, f: &mut std::fmt::Formatter<'_>) -> std::fmt::Result {
        f.write_str("delete empty folders")
    }
}

impl Tool for DeleteEmptyFolders {
    fn enabled_when(&self) -> crate::domain::EnabledWhen {
        EnabledWhen::Always
    }

    fn config_section<'a>(
        &self,
        apps: &'a crate::config::ApplicationSection,
    ) -> Option<&'a dyn crate::config::Application> {
        Some(apps.delete_empty_folders.as_ref()?)
    }
}

pub fn format_command() -> Result<Option<ToolCallFromApp>> {
    let command = get_rta_command(&GetRTACmdArgs {
        app: &rta::applications::DeleteEmptyFolders {},
        args: vec![],
    })?;
    Ok(command.map(|command| ToolCallFromApp {
        operation: Operation::Fix,
        stack: None,
        name: S("delete empty folders"),
        command,
        files: None,
    }))
}
