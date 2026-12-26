use crate::apps::{GetRTACmdArgs, get_rta_command};
use crate::config::{Application, ApplicationSection, Config};
use crate::domain::{DetectedStack, EnabledWhen, Fix, Operation, Result, Tool};
use crate::subshell::ToolCallFromApp;
use std::fmt::Display;

pub struct Sqlfmt;

impl Display for Sqlfmt {
    fn fmt(&self, f: &mut std::fmt::Formatter<'_>) -> std::fmt::Result {
        f.write_str("sqlfmt")
    }
}

impl Tool for Sqlfmt {
    fn enabled_when(&self) -> EnabledWhen {
        EnabledWhen::Always
    }

    fn config_section<'a>(&self, apps: &'a ApplicationSection) -> Option<&'a dyn Application> {
        Some(apps.sqlfmt.as_ref()?)
    }
}

impl Fix for Sqlfmt {
    fn fix_commands(&self, stack: &DetectedStack, config: &Config) -> Result<Vec<ToolCallFromApp>> {
        let ignores = config.ignores_for(self, Operation::Fix)?;
        let command = get_rta_command(&GetRTACmdArgs {
            app: &rta::applications::Sqlfmt {},
            args: vec![],
        })?;
        Ok(command
            .into_iter()
            .map(|command| ToolCallFromApp {
                operation: Operation::Fix,
                stack: Some(stack.stack.stack_type()),
                name: self.to_string(),
                command,
                files: Some(stack.files.except(&ignores)),
            })
            .collect())
    }

    fn unsafe_fix_commands(
        &self,
        _stack: &DetectedStack,
        _config: &Config,
    ) -> Result<Vec<ToolCallFromApp>> {
        Ok(vec![])
    }
}
