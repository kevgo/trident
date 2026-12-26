use crate::apps::{GetRTACmdArgs, get_rta_command};
use crate::config::{Application, ApplicationSection, Config};
use crate::domain::{DetectedStack, EnabledWhen, Fix, Lint, Operation, Result, Tool};
use crate::subshell::ToolCallFromApp;
use big_s::S;
use std::fmt::Display;

pub struct Ruff;

impl Display for Ruff {
    fn fmt(&self, f: &mut std::fmt::Formatter<'_>) -> std::fmt::Result {
        f.write_str("Ruff")
    }
}

impl Tool for Ruff {
    fn enabled_when(&self) -> EnabledWhen {
        EnabledWhen::Always
        //     .contains_any(&["ruff.toml", "ruff.toml.json"])
    }

    fn config_section<'a>(&self, apps: &'a ApplicationSection) -> Option<&'a dyn Application> {
        Some(apps.ruff.as_ref()?)
    }
}

impl Lint for Ruff {
    fn lint_commands(
        &self,
        stack: &DetectedStack,
        config: &Config,
    ) -> Result<Option<ToolCallFromApp>> {
        let ignores = config.ignores_for(self, Operation::Lint)?;
        let command = get_rta_command(&GetRTACmdArgs {
            app: &rta::applications::Ruff {},
            args: vec![S("check")],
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

impl Fix for Ruff {
    fn fix_commands(&self, stack: &DetectedStack, config: &Config) -> Result<Vec<ToolCallFromApp>> {
        let mut commands = Vec::with_capacity(2);

        // NOTE: Ruff has separate commands for formatting and linting
        // until https://github.com/astral-sh/ruff/issues/8232 ships.

        // run "ruff format --check"
        let ignores = config.ignores_for(self, Operation::Fix)?;
        let ruff = rta::applications::Ruff {};
        let command = get_rta_command(&GetRTACmdArgs {
            app: &ruff,
            args: vec![S("check"), S("--fix")],
        })?;
        if let Some(command) = command {
            commands.push(ToolCallFromApp {
                operation: Operation::Fix,
                stack: Some(stack.stack.stack_type()),
                name: self.to_string(),
                command,
                files: Some(stack.files.except(&ignores)),
            });
        }

        // run "ruff format"
        let command = get_rta_command(&GetRTACmdArgs {
            app: &ruff,
            args: vec![S("format")],
        })?;
        if let Some(command) = command {
            commands.push(ToolCallFromApp {
                operation: Operation::Format,
                stack: Some(stack.stack.stack_type()),
                name: self.to_string(),
                command,
                files: Some(stack.files.except(&ignores)),
            });
        }

        Ok(commands)
    }

    fn unsafe_fix_commands(
        &self,
        stack: &DetectedStack,
        config: &Config,
    ) -> Result<Vec<ToolCallFromApp>> {
        let mut executables = Vec::with_capacity(2);

        // run "ruff format --check"
        let ignores = config.ignores_for(self, Operation::FixUnsafe)?;
        let ruff = rta::applications::Ruff {};
        let command = get_rta_command(&GetRTACmdArgs {
            app: &ruff,
            args: vec![S("check"), S("--fix"), S("--unsafe-fixes")],
        })?;
        if let Some(command) = command {
            executables.push(ToolCallFromApp {
                operation: Operation::FixUnsafe,
                stack: Some(stack.stack.stack_type()),
                name: self.to_string(),
                command,
                files: Some(stack.files.except(&ignores)),
            });
        }

        // run "ruff format"
        let command = get_rta_command(&GetRTACmdArgs {
            app: &ruff,
            args: vec![S("format")],
        })?;
        if let Some(command) = command {
            executables.push(ToolCallFromApp {
                operation: Operation::Format,
                stack: Some(stack.stack.stack_type()),
                name: self.to_string(),
                command,
                files: Some(stack.files.except(&ignores)),
            });
        }

        Ok(executables)
    }
}
