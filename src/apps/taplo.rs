use crate::apps::RtaFileCall;
use crate::config::{Application, ApplicationSection, Config};
use crate::domain::{DetectedStack, EnabledWhen, Fix, Lint, Operation, Result, Tool};
use crate::subshell::ToolCall;
use big_s::S;
use std::fmt::Display;

pub struct Taplo;

impl Display for Taplo {
    fn fmt(&self, f: &mut std::fmt::Formatter<'_>) -> std::fmt::Result {
        f.write_str("Taplo")
    }
}

impl Tool for Taplo {
    fn enabled_when(&self) -> EnabledWhen {
        EnabledWhen::Always
    }

    fn config_section<'a>(&self, apps: &'a ApplicationSection) -> Option<&'a dyn Application> {
        Some(apps.taplo.as_ref()?)
    }
}

impl Lint for Taplo {
    fn lint_commands(&self, stack: &DetectedStack, config: &Config) -> Result<Option<ToolCall>> {
        let ignores = config.ignores_for(self, Operation::Lint)?;
        RtaFileCall {
            app: &rta::applications::Taplo {},
            args: vec![S("lint")],
            operation: Operation::Lint,
            stack: stack.stack.stack_type(),
            name: self.to_string(),
            files: stack.files.except(&ignores),
        }
        .resolve()
    }
}

impl Fix for Taplo {
    fn fix_commands(&self, stack: &DetectedStack, config: &Config) -> Result<Vec<ToolCall>> {
        let ignores = config.ignores_for(self, Operation::Fix)?;
        let call = RtaFileCall {
            app: &rta::applications::Taplo {},
            args: vec![S("format")],
            operation: Operation::Fix,
            stack: stack.stack.stack_type(),
            name: self.to_string(),
            files: stack.files.except(&ignores),
        }
        .resolve()?;
        Ok(call.into_iter().collect())
    }

    fn unsafe_fix_commands(&self, stack: &DetectedStack, config: &Config) -> Result<Vec<ToolCall>> {
        let ignores = config.ignores_for(self, Operation::FixUnsafe)?;
        let call = RtaFileCall {
            app: &rta::applications::Taplo {},
            args: vec![S("format"), S("--force")],
            operation: Operation::FixUnsafe,
            stack: stack.stack.stack_type(),
            name: self.to_string(),
            files: stack.files.except(&ignores),
        }
        .resolve()?;
        Ok(call.into_iter().collect())
    }
}
