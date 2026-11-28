//! helpers for tests that involve Git Town

use crate::domain::Result;
use crate::git::GitCommandExt;
use crate::git::Repo;
use std::path::Path;
use std::process::Stdio;

/// creates a Git repo that is configured for Git Town
pub(crate) fn gittown_repo(path: &Path) -> Result<Repo> {
    let repo = Repo::init(path)?;
    repo.git_command()
        .args(["config", "git-town.main-branch", "main"])
        .run()?;
    Ok(repo)
}

/// creates a Git Town branch with the given name as a child of the current branch
pub(crate) fn append_branch(repo: &Repo, name: &str) -> Result<()> {
    repo.git_command()
        .args(["town", "append", name])
        .stdout(Stdio::null())
        .stderr(Stdio::null())
        .run()
}

/// indicates whether the Git Town executable is available on this machine
pub(crate) fn git_town_installed() -> bool {
    which::which("git-town").is_ok()
}
