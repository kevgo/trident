use crate::apps::{GetRTACmdArgs, get_rta_command};
use crate::config::{Application, ApplicationSection, Config};
use crate::domain::{DetectedStack, EnabledWhen, Fix, Operation, Result, Tool};
use crate::subshell::ToolCallFromApp;
use big_s::S;
use std::fmt::Display;

pub struct Ghokin;

impl Display for Ghokin {
    fn fmt(&self, f: &mut std::fmt::Formatter<'_>) -> std::fmt::Result {
        f.write_str("Ghokin")
    }
}

impl Tool for Ghokin {
    fn enabled_when(&self) -> EnabledWhen {
        EnabledWhen::Always
    }

    fn config_section<'a>(&self, apps: &'a ApplicationSection) -> Option<&'a dyn Application> {
        Some(apps.ghokin.as_ref()?)
    }
}

impl Fix for Ghokin {
    fn fix_commands(&self, stack: &DetectedStack, config: &Config) -> Result<Vec<ToolCallFromApp>> {
        let ignores = config.ignores_for(self, Operation::Fix)?;
        let command = get_rta_command(&GetRTACmdArgs {
            app: &rta::applications::Ghokin {},
            args: vec![S("fmt"), S("replace")],
        })?;
        Ok(command
            .into_iter()
            .map(|command| ToolCallFromApp {
                operation: Operation::Fix,
                stack: Some(stack.stack.stack_type()),
                name: self.to_string(),
                command,
                files: Some(stack.files.except(&ignores).strip_relative_prefixes()),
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
