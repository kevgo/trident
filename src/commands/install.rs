use crate::domain::{Result, UserError};
use std::path::Path;
use std::process::ExitCode;

/// installs all tools listed in the `run-that-app` config file without running them
pub fn install() -> Result<ExitCode> {
    if !Path::new(rta::FILE_NAME).is_file() {
        return Err(UserError::NoRunThatAppFile {
            filename: rta::FILE_NAME.to_string(),
        });
    }
    let all_apps = rta::applications::all();
    rta::commands::install_all(&all_apps).map_err(|err| UserError::Rta { err })
}
