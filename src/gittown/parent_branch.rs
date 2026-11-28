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
    use crate::git::Repo;
    use crate::gittown::testing::{append_branch, git_town_installed, gittown_repo};
    use big_s::S;
    use tempfile::TempDir;

    #[test]
    fn none_when_unconfigured() {
        let dir = TempDir::new().unwrap();
        let repo = Repo::init(dir.path()).unwrap();
        let have = parent_branch(&repo);
        let want = None;
        pretty::assert_eq!(have, want);
    }

    #[test]
    fn none_on_main_branch() {
        let dir = TempDir::new().unwrap();
        let repo = gittown_repo(dir.path()).unwrap();
        let have = parent_branch(&repo);
        let want = None;
        pretty::assert_eq!(have, want);
    }

    #[test]
    fn none_when_feature_has_no_parent() {
        let dir = TempDir::new().unwrap();
        let repo = gittown_repo(dir.path()).unwrap();
        repo.create_and_switch_to_branch("feature").unwrap();
        let have = parent_branch(&repo);
        let want = None;
        pretty::assert_eq!(have, want);
    }

    #[test]
    fn parent_of_stacked_branch() {
        if !git_town_installed() {
            return;
        }
        let dir = TempDir::new().unwrap();
        let repo = gittown_repo(dir.path()).unwrap();
        append_branch(&repo, "parent").unwrap();
        let have = parent_branch(&repo);
        let want = Some(S("main"));
        pretty::assert_eq!(have, want);
        append_branch(&repo, "child").unwrap();
        let have = parent_branch(&repo);
        let want = Some(S("parent"));
        pretty::assert_eq!(have, want);
    }
}
