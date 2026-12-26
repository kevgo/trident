use crate::apps::{GetRTACmdArgs, get_rta_command};
use crate::config::{Application, ApplicationSection, Config};
use crate::domain::{DetectedStack, EnabledWhen, Fix, Operation, Result, StackType, Tool};
use crate::subshell::ToolCallFromApp;
use big_s::S;
use std::fmt::Display;

pub struct CucumberSort;

impl Display for CucumberSort {
    fn fmt(&self, f: &mut std::fmt::Formatter<'_>) -> std::fmt::Result {
        f.write_str("cucumber-sort")
    }
}

impl Tool for CucumberSort {
    fn enabled_when(&self) -> EnabledWhen {
        EnabledWhen::FilePresent {
            filename: "cucumber-sort.json",
            stack_type: StackType::Json,
        }
    }

    fn config_section<'a>(&self, apps: &'a ApplicationSection) -> Option<&'a dyn Application> {
        Some(apps.cucumber_sort.as_ref()?)
    }
}

impl Fix for CucumberSort {
    fn fix_commands(
        &self,
        stack: &DetectedStack,
        _config: &Config,
    ) -> Result<Vec<ToolCallFromApp>> {
        let command = get_rta_command(&GetRTACmdArgs {
            app: &rta::applications::CucumberSort {},
            args: vec![S("format")],
        })?;
        Ok(command
            .into_iter()
            .map(|command| ToolCallFromApp {
                operation: Operation::Fix,
                stack: Some(stack.stack.stack_type()),
                name: self.to_string(),
                command,
                files: None,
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
