use crate::git::GitCommandExt;
use crate::git::Repo;

/// provides the parent branch that Git Town has stored for the current branch
///
/// Returns None if Git Town isn't installed or doesn't know a parent for the current branch,
/// for example because the current branch is the main branch.
pub(crate) fn parent_branch(repo: &Repo) -> Option<String> {
    repo.git_command()
        .args(["town", "config", "get-parent"])
        .run_stdout_trimmed()
        .ok()
        .filter(|parent| !parent.is_empty())
}

#[cfg(test)]
mod tests {
    use super::parent_branch;
    use crate::domain::Result;
    use crate::git::Repo;
    use crate::gittown::testing::{append_branch, git_town_installed, gittown_repo};
    use tempfile::TempDir;

    #[test]
    fn none_when_unconfigured() -> Result<()> {
        let dir = TempDir::new().unwrap();
        let repo = Repo::init(dir.path())?;
        pretty::assert_eq!(parent_branch(&repo), None);
        Ok(())
    }

    #[test]
    fn none_on_main_branch() -> Result<()> {
        let dir = TempDir::new().unwrap();
        let repo = gittown_repo(dir.path())?;
        pretty::assert_eq!(parent_branch(&repo), None);
        Ok(())
    }

    #[test]
    fn none_when_feature_has_no_parent() -> Result<()> {
        let dir = TempDir::new().unwrap();
        let repo = gittown_repo(dir.path())?;
        repo.create_and_switch_to_branch("feature")?;
        pretty::assert_eq!(parent_branch(&repo), None);
        Ok(())
    }

    #[test]
    fn parent_of_stacked_branch() -> Result<()> {
        if !git_town_installed() {
            return Ok(());
        }
        let dir = TempDir::new().unwrap();
        let repo = gittown_repo(dir.path())?;
        append_branch(&repo, "parent")?;
        pretty::assert_eq!(parent_branch(&repo), Some("main".to_string()));
        append_branch(&repo, "child")?;
        pretty::assert_eq!(parent_branch(&repo), Some("parent".to_string()));
        Ok(())
    }
}
