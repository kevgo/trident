use crate::apps::{GetRTACmdArgs, get_rta_command};
use crate::config::{Application, ApplicationSection, Config};
use crate::domain::{DetectedStack, EnabledWhen, Fix, Lint, Operation, Result, Tool};
use crate::subshell::ToolCallFromApp;
use big_s::S;
use std::fmt::Display;

pub struct Biome;

impl Display for Biome {
    fn fmt(&self, f: &mut std::fmt::Formatter<'_>) -> std::fmt::Result {
        f.write_str("Biome")
    }
}

impl Tool for Biome {
    fn enabled_when(&self) -> EnabledWhen {
        EnabledWhen::Always
        // detected_stacks.has_file(StackType::Json, "biome.json")
        //     || detected_stacks.has_file(StackType::Unknown, "biome.jsonc")
    }

    fn config_section<'a>(&self, apps: &'a ApplicationSection) -> Option<&'a dyn Application> {
        Some(apps.biome.as_ref()?)
    }
}

impl Lint for Biome {
    fn lint_commands(
        &self,
        stack: &DetectedStack,
        config: &Config,
    ) -> Result<Option<ToolCallFromApp>> {
        let ignores = config.ignores_for(self, Operation::Lint)?;
        let command = get_rta_command(&GetRTACmdArgs {
            app: &rta::applications::Biome {},
            args: vec![S("lint")],
        })?;
        Ok(command.map(|command| ToolCallFromApp {
            operation: Operation::Lint,
            stack: Some(stack.stack.stack_type()),
            name: self.to_string(),
            command,
            files: Some(stack.files.except(&ignores)),
        }))
    }
}

impl Fix for Biome {
    fn fix_commands(&self, stack: &DetectedStack, config: &Config) -> Result<Vec<ToolCallFromApp>> {
        let ignores = config.ignores_for(self, Operation::Fix)?;
        let command = get_rta_command(&GetRTACmdArgs {
            app: &rta::applications::Biome {},
            args: vec![S("format"), S("--write")],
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
        stack: &DetectedStack,
        config: &Config,
    ) -> Result<Vec<ToolCallFromApp>> {
        let ignores = config.ignores_for(self, Operation::FixUnsafe)?;
        let command = get_rta_command(&GetRTACmdArgs {
            app: &rta::applications::Biome {},
            args: vec![S("lint"), S("--write"), S("--unsafe")],
        })?;
        Ok(command
            .into_iter()
            .map(|command| ToolCallFromApp {
                operation: Operation::FixUnsafe,
                stack: Some(stack.stack.stack_type()),
                name: self.to_string(),
                command,
                files: Some(stack.files.except(&ignores)),
            })
            .collect())
    }
}
