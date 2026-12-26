use crate::apps::RtaFileCall;
use crate::config::{Application, ApplicationSection, Config};
use crate::domain::{DetectedStack, EnabledWhen, Lint, Operation, Result, StackType, Tool};
use crate::subshell::ToolCall;
use std::fmt::Display;

pub struct Pyright;

impl Display for Pyright {
    fn fmt(&self, f: &mut std::fmt::Formatter<'_>) -> std::fmt::Result {
        f.write_str("Pyright")
    }
}

impl Tool for Pyright {
    fn enabled_when(&self) -> EnabledWhen {
        EnabledWhen::FilePresent {
            filename: "pyrightconfig.json",
            stack_type: StackType::Json,
        }
    }

    fn config_section<'a>(&self, apps: &'a ApplicationSection) -> Option<&'a dyn Application> {
        Some(apps.pyright.as_ref()?)
    }
}

impl Lint for Pyright {
    fn lint_commands(&self, stack: &DetectedStack, config: &Config) -> Result<Option<ToolCall>> {
        let ignores = config.ignores_for(self, Operation::Lint)?;
        RtaFileCall {
            app: &rta::applications::Pyright {},
            args: vec![],
            operation: Operation::TypeCheck,
            stack: stack.stack.stack_type(),
            name: self.to_string(),
            files: stack.files.except(&ignores),
        }
        .resolve()
    }
}
