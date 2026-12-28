use crate::apps::RtaFileCall;
use crate::config::{Application, ApplicationSection, Config};
use crate::domain::{DetectedStack, EnabledWhen, Fix, Lint, Operation, Result, Tool};
use crate::subshell::ToolCall;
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
    fn lint_commands(&self, stack: &DetectedStack, config: &Config) -> Result<Option<ToolCall>> {
        let ignores = config.ignores_for(self, Operation::Lint)?;
        RtaFileCall {
            app: &rta::applications::Ruff {},
            args: vec![S("check")],
            operation: Operation::Lint,
            stack: stack.stack.stack_type(),
            name: self.to_string(),
            files: stack.files.except(&ignores),
        }
        .resolve()
    }
}

impl Fix for Ruff {
    fn fix_commands(&self, stack: &DetectedStack, config: &Config) -> Result<Vec<ToolCall>> {
        let mut commands = Vec::with_capacity(2);

        // NOTE: Ruff has separate commands for formatting and linting
        // until https://github.com/astral-sh/ruff/issues/8232 ships.

        // run "ruff format --check"
        let ignores = config.ignores_for(self, Operation::Fix)?;
        let ruff = rta::applications::Ruff {};
        commands.extend(
            RtaFileCall {
                app: &ruff,
                args: vec![S("check"), S("--fix")],
                operation: Operation::Fix,
                stack: stack.stack.stack_type(),
                name: self.to_string(),
                files: stack.files.except(&ignores),
            }
            .resolve()?,
        );

        // run "ruff format"
        commands.extend(
            RtaFileCall {
                app: &ruff,
                args: vec![S("format")],
                operation: Operation::Format,
                stack: stack.stack.stack_type(),
                name: self.to_string(),
                files: stack.files.except(&ignores),
            }
            .resolve()?,
        );

        Ok(commands)
    }

    fn unsafe_fix_commands(&self, stack: &DetectedStack, config: &Config) -> Result<Vec<ToolCall>> {
        let mut executables = Vec::with_capacity(2);

        // run "ruff format --check"
        let ignores = config.ignores_for(self, Operation::FixUnsafe)?;
        let ruff = rta::applications::Ruff {};
        executables.extend(
            RtaFileCall {
                app: &ruff,
                args: vec![S("check"), S("--fix"), S("--unsafe-fixes")],
                operation: Operation::FixUnsafe,
                stack: stack.stack.stack_type(),
                name: self.to_string(),
                files: stack.files.except(&ignores),
            }
            .resolve()?,
        );

        // run "ruff format"
        executables.extend(
            RtaFileCall {
                app: &ruff,
                args: vec![S("format")],
                operation: Operation::Format,
                stack: stack.stack.stack_type(),
                name: self.to_string(),
                files: stack.files.except(&ignores),
            }
            .resolve()?,
        );

        Ok(executables)
    }
}
