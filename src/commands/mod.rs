mod ci;
mod fix;
mod fix_unsafe;
mod full;
pub mod init_config;
mod install;
mod lint;
mod pitstop;
mod post_edit;
mod precommit;
mod test;
mod update_tools;

use crate::cli::input::{CLIScope, ScopeFlag};
use crate::domain::{FilesInScope, FilesInWorkspace, Ignores, Result, StacksToTest};
use crate::git::Repo;
pub use ci::ci;
pub use fix::fix;
pub use fix_unsafe::fix_unsafe;
pub use full::full;
pub use init_config::init_config;
pub use install::install;
pub use lint::lint;
pub use pitstop::pitstop;
pub use post_edit::post_edit;
pub use precommit::precommit;
pub use test::test;
pub use update_tools::update_tools;

/// arguments for [`load_files_in_scope`] and [`load_stacks_to_test`]
#[derive(Clone, Copy)]
pub(crate) struct LoadFilesInScopeArgs<'a> {
    /// value of the CLI `--scope` flag
    pub(crate) scope_flag: ScopeFlag,

    /// the scope to use when `--scope` is omitted, if none is given, use the smallest change: uncommitted files, or branch, or all files
    pub(crate) default_scope: Option<CLIScope>,

    /// the Git repository in the current directory
    pub(crate) repo: Option<&'a Repo>,

    /// the files to ignore
    pub(crate) ignores: &'a Ignores,
}

/// provides the files that the given scope covers, including the ones it deletes or renames away
///
/// Commands derive the files they process from it via [`FilesToLint`](crate::domain::FilesToLint)
/// and [`FilesToFix`](crate::domain::FilesToFix).
/// Falls back to all files in the workspace if Git doesn't work.
pub(crate) fn load_files_in_scope(
    LoadFilesInScopeArgs {
        scope_flag,
        default_scope,
        repo,
        ignores,
    }: LoadFilesInScopeArgs,
) -> FilesInScope {
    let Some(repo) = repo else {
        return all_files(ignores);
    };
    let files = match scope_flag.scope.or(default_scope) {
        Some(merged_scope) => files_in_scope(merged_scope, repo, ignores),
        None => infer_files(repo, ignores),
    };
    files.unwrap_or_else(|err| {
        err.print();
        println!("processing all files instead");
        all_files(ignores)
    })
}

/// provides the files in scope again after tools have changed files in the workspace
///
/// The scope keeps all files that it covered before.
/// A scope of changes additionally covers the uncommitted changes that exist now,
/// with their current status.
pub(crate) fn reload_files_in_scope(
    files_in_scope: FilesInScope,
    repo: Option<&Repo>,
    ignores: &Ignores,
) -> FilesInScope {
    match files_in_scope {
        FilesInScope::All(_) => all_files(ignores),
        FilesInScope::Changes(changes) => {
            let Some(repo) = repo else {
                return FilesInScope::Changes(changes);
            };
            match repo.uncommitted_changes() {
                Ok(uncommitted) => FilesInScope::Changes(uncommitted.merge(changes)),
                Err(err) => {
                    err.print();
                    FilesInScope::Changes(changes)
                }
            }
        }
    }
}

/// provides the stacks whose tests to run for the given files in scope,
/// which [`load_files_in_scope`] loaded using the same arguments
///
/// The workspace doesn't contain removed files.
/// When the arguments request all files, this therefore also tests the stacks
/// of the files that the current branch removes.
/// An inferred scope covers all files only when the branch has no changes, so there is nothing to add then.
pub(crate) fn load_stacks_to_test(
    args: LoadFilesInScopeArgs,
    files_in_scope: &FilesInScope,
) -> StacksToTest {
    let mut stacks = StacksToTest::from_files(files_in_scope, args.ignores);
    if let FilesInScope::All(_) = files_in_scope
        && args.scope_flag.scope.or(args.default_scope) == Some(CLIScope::All)
        && let Some(repo) = args.repo
        // processing all files doesn't otherwise need Git, so don't fail if Git doesn't work
        && let Ok(branch_changes) = repo.branch_changes()
    {
        stacks.add_removed(&branch_changes, args.ignores);
    }
    stacks
}

/// provides the files that the given scope covers
fn files_in_scope(scope: CLIScope, repo: &Repo, ignores: &Ignores) -> Result<FilesInScope> {
    match scope {
        CLIScope::All => Ok(all_files(ignores)),
        CLIScope::Uncommitted => Ok(FilesInScope::Changes(repo.uncommitted_changes()?)),
        CLIScope::Branch => Ok(FilesInScope::Changes(repo.branch_changes()?)),
    }
}

/// performs the flexible scope detection
/// uncommitted changes OR branch changes OR all files
fn infer_files(repo: &Repo, ignores: &Ignores) -> Result<FilesInScope> {
    // try uncommitted changes
    let uncommitted = repo.uncommitted_changes()?;
    if !uncommitted.is_empty() {
        return Ok(FilesInScope::Changes(uncommitted));
    }
    // here there are no uncommitted changes --> try the branch changes
    let branch = repo.branch_committed_changes()?;
    if !branch.is_empty() {
        return Ok(FilesInScope::Changes(branch));
    }
    // here the branch is empty --> check all files
    Ok(all_files(ignores))
}

/// provides all files in the workspace
fn all_files(ignores: &Ignores) -> FilesInScope {
    FilesInScope::All(FilesInWorkspace::load(ignores))
}

#[cfg(test)]
mod tests {
    use super::{
        LoadFilesInScopeArgs, all_files, files_in_scope, infer_files, load_files_in_scope,
        reload_files_in_scope,
    };
    use crate::cli::input::{CLIScope, ScopeFlag};
    use crate::domain::ChangeType::{Changed, Removed};
    use crate::domain::{FileChange, FileChanges, FilesInScope, Ignores, Result};
    use crate::git::{GitCommandExt, Repo};
    use tempfile::TempDir;

    /// resolves the scope for the given flag and default scope
    fn determine_files(
        flag: ScopeFlag,
        default_scope: Option<CLIScope>,
        repo: Option<&Repo>,
        ignores: &Ignores,
    ) -> FilesInScope {
        load_files_in_scope(LoadFilesInScopeArgs {
            scope_flag: flag,
            default_scope,
            repo,
            ignores,
        })
    }

    /// all files in the workspace
    fn all() -> FilesInScope {
        all_files(&Ignores::empty())
    }

    #[test]
    fn uncommitted_includes_only_uncommitted_files() -> Result<()> {
        let dir = TempDir::new().unwrap();
        let repo = Repo::init(dir.path())?;
        repo.create_and_commit_file("committed.md")?;
        repo.create_unstaged_file("untracked.md");
        let have = files_in_scope(CLIScope::Uncommitted, &repo, &Ignores::empty())?;
        let want = FilesInScope::Changes(FileChanges(vec![FileChange {
            file: "untracked.md".into(),
            change: Changed,
        }]));
        pretty::assert_eq!(have, want);
        Ok(())
    }

    #[test]
    fn branch_includes_committed_and_uncommitted_files() -> Result<()> {
        let dir = TempDir::new().unwrap();
        let repo = Repo::init(dir.path())?;
        repo.create_and_commit_file("on-main.md")?;
        repo.create_and_switch_to_branch("feature")?;
        repo.create_and_commit_file("on-branch.md")?;
        repo.create_unstaged_file("untracked.md");
        let have = files_in_scope(CLIScope::Branch, &repo, &Ignores::empty())?;
        let want = FilesInScope::Changes(FileChanges(vec![
            FileChange {
                file: "on-branch.md".into(),
                change: Changed,
            },
            FileChange {
                file: "untracked.md".into(),
                change: Changed,
            },
        ]));
        pretty::assert_eq!(have, want);
        Ok(())
    }

    #[test]
    fn every_scope_is_all_without_git_repo() {
        let want = all();
        for scope in [CLIScope::All, CLIScope::Uncommitted, CLIScope::Branch] {
            let flag = ScopeFlag { scope: Some(scope) };
            pretty::assert_eq!(determine_files(flag, None, None, &Ignores::empty()), want);
            let no_flag = ScopeFlag { scope: None };
            pretty::assert_eq!(
                determine_files(no_flag, Some(scope), None, &Ignores::empty()),
                want
            );
        }
    }

    #[test]
    fn infer_all_without_git_repo() {
        let no_flag = ScopeFlag { scope: None };
        pretty::assert_eq!(
            determine_files(no_flag, None, None, &Ignores::empty()),
            all()
        );
    }

    #[test]
    fn infer_uncommitted_when_uncommitted_files_exist() {
        let dir = TempDir::new().unwrap();
        let repo = Repo::init(dir.path()).unwrap();
        repo.create_and_commit_file("on-main.md").unwrap();
        repo.create_and_switch_to_branch("feature").unwrap();
        repo.create_and_commit_file("on-branch.md").unwrap();
        repo.create_unstaged_file("untracked.md");
        let no_flag = ScopeFlag { scope: None };
        let have = determine_files(no_flag, None, Some(&repo), &Ignores::empty());
        let want = FilesInScope::Changes(FileChanges(vec![FileChange {
            file: "untracked.md".into(),
            change: Changed,
        }]));
        pretty::assert_eq!(have, want);
    }

    #[test]
    fn infer_branch_when_clean_tree_has_branch_changes() {
        let dir = TempDir::new().unwrap();
        let repo = Repo::init(dir.path()).unwrap();
        repo.create_and_commit_file("on-main.md").unwrap();
        repo.create_and_switch_to_branch("feature").unwrap();
        repo.create_and_commit_file("on-branch.md").unwrap();
        let no_flag = ScopeFlag { scope: None };
        let have = determine_files(no_flag, None, Some(&repo), &Ignores::empty());
        let want = FilesInScope::Changes(FileChanges(vec![FileChange {
            file: "on-branch.md".into(),
            change: Changed,
        }]));
        pretty::assert_eq!(have, want);
    }

    #[test]
    fn infer_uncommitted_when_only_uncommitted_deletions_exist() {
        let dir = TempDir::new().unwrap();
        let repo = Repo::init(dir.path()).unwrap();
        repo.create_and_commit_file("on-main.md").unwrap();
        std::fs::remove_file(repo.file_path("on-main.md")).unwrap();
        let no_flag = ScopeFlag { scope: None };
        let have = determine_files(no_flag, None, Some(&repo), &Ignores::empty());
        let want = FilesInScope::Changes(FileChanges(vec![FileChange {
            file: "on-main.md".into(),
            change: Removed,
        }]));
        pretty::assert_eq!(have, want);
    }

    #[test]
    fn infer_branch_when_branch_only_deletes_files() {
        let dir = TempDir::new().unwrap();
        let repo = Repo::init(dir.path()).unwrap();
        repo.create_and_commit_file("on-main.md").unwrap();
        repo.create_and_switch_to_branch("feature").unwrap();
        repo.git_command()
            .args(["rm", "--quiet", "on-main.md"])
            .run()
            .unwrap();
        repo.git_command()
            .args(["commit", "--quiet", "--no-gpg-sign", "--message=Delete"])
            .run()
            .unwrap();
        let no_flag = ScopeFlag { scope: None };
        let have = determine_files(no_flag, None, Some(&repo), &Ignores::empty());
        let want = FilesInScope::Changes(FileChanges(vec![FileChange {
            file: "on-main.md".into(),
            change: Removed,
        }]));
        pretty::assert_eq!(have, want);
    }

    #[test]
    fn infer_all_when_clean_tree_on_main() {
        let dir = TempDir::new().unwrap();
        let repo = Repo::init(dir.path()).unwrap();
        repo.create_and_commit_file("on-main.md").unwrap();
        let no_flag = ScopeFlag { scope: None };
        let have = determine_files(no_flag, None, Some(&repo), &Ignores::empty());
        pretty::assert_eq!(have, all());
    }

    #[test]
    fn infer_all_when_clean_tree_on_empty_feature_branch() {
        let dir = TempDir::new().unwrap();
        let repo = Repo::init(dir.path()).unwrap();
        repo.create_and_commit_file("on-main.md").unwrap();
        repo.create_and_switch_to_branch("feature").unwrap();
        let no_flag = ScopeFlag { scope: None };
        let have = determine_files(no_flag, None, Some(&repo), &Ignores::empty());
        pretty::assert_eq!(have, all());
    }

    #[test]
    fn resolve_uses_explicit_scope() -> Result<()> {
        let dir = TempDir::new().unwrap();
        let repo = Repo::init(dir.path())?;
        repo.create_unstaged_file("untracked.md");
        let explicit = ScopeFlag {
            scope: Some(CLIScope::All),
        };
        let have = determine_files(explicit, None, Some(&repo), &Ignores::empty());
        pretty::assert_eq!(have, all());
        Ok(())
    }

    #[test]
    fn resolve_infers_when_scope_omitted() -> Result<()> {
        let dir = TempDir::new().unwrap();
        let repo = Repo::init(dir.path())?;
        repo.create_unstaged_file("untracked.md");
        let omitted = ScopeFlag { scope: None };
        let have = determine_files(omitted, None, Some(&repo), &Ignores::empty());
        let want = FilesInScope::Changes(FileChanges(vec![FileChange {
            file: "untracked.md".into(),
            change: Changed,
        }]));
        pretty::assert_eq!(have, want);
        Ok(())
    }

    #[test]
    fn uses_default_scope_when_flag_omitted() -> Result<()> {
        let dir = TempDir::new().unwrap();
        let repo = Repo::init(dir.path())?;
        repo.create_unstaged_file("untracked.md");
        let omitted = ScopeFlag { scope: None };
        let have = determine_files(omitted, Some(CLIScope::All), Some(&repo), &Ignores::empty());
        pretty::assert_eq!(have, all());
        Ok(())
    }

    #[test]
    fn flag_overrides_default_scope() -> Result<()> {
        let dir = TempDir::new().unwrap();
        let repo = Repo::init(dir.path())?;
        repo.create_unstaged_file("untracked.md");
        let explicit = ScopeFlag {
            scope: Some(CLIScope::Uncommitted),
        };
        let have = determine_files(
            explicit,
            Some(CLIScope::All),
            Some(&repo),
            &Ignores::empty(),
        );
        let want = FilesInScope::Changes(FileChanges(vec![FileChange {
            file: "untracked.md".into(),
            change: Changed,
        }]));
        pretty::assert_eq!(have, want);
        Ok(())
    }

    #[test]
    fn git_failure_is_an_error() -> Result<()> {
        let dir = TempDir::new().unwrap();
        let repo = Repo::init(dir.path())?;
        std::fs::remove_dir_all(dir.path().join(".git")).unwrap();
        let ignores = Ignores::empty();
        assert!(files_in_scope(CLIScope::Uncommitted, &repo, &ignores).is_err());
        assert!(files_in_scope(CLIScope::Branch, &repo, &ignores).is_err());
        assert!(infer_files(&repo, &ignores).is_err());
        Ok(())
    }

    #[test]
    fn git_failure_uses_all_files() -> Result<()> {
        let dir = TempDir::new().unwrap();
        let repo = Repo::init(dir.path())?;
        std::fs::remove_dir_all(dir.path().join(".git")).unwrap();
        let want = all();
        for scope in [Some(CLIScope::Uncommitted), Some(CLIScope::Branch), None] {
            let flag = ScopeFlag { scope };
            let have = determine_files(flag, None, Some(&repo), &Ignores::empty());
            pretty::assert_eq!(have, want);
        }
        Ok(())
    }

    #[test]
    fn reload_adds_files_that_tools_changed() -> Result<()> {
        let dir = TempDir::new().unwrap();
        let repo = Repo::init(dir.path())?;
        repo.create_and_commit_file("on-main.md")?;
        repo.create_and_commit_file("generated.md")?;
        repo.create_and_switch_to_branch("feature")?;
        repo.create_and_commit_file("on-branch.md")?;
        let no_flag = ScopeFlag { scope: None };
        let before = determine_files(no_flag, None, Some(&repo), &Ignores::empty());
        // a tool changes another file
        std::fs::write(repo.file_path("generated.md"), "changed content").unwrap();
        let have = reload_files_in_scope(before, Some(&repo), &Ignores::empty());
        let want = FilesInScope::Changes(FileChanges(vec![
            FileChange {
                file: "generated.md".into(),
                change: Changed,
            },
            FileChange {
                file: "on-branch.md".into(),
                change: Changed,
            },
        ]));
        pretty::assert_eq!(have, want);
        Ok(())
    }

    #[test]
    fn reload_uses_current_status_of_files() -> Result<()> {
        let dir = TempDir::new().unwrap();
        let repo = Repo::init(dir.path())?;
        repo.create_and_commit_file("on-main.md")?;
        repo.create_and_switch_to_branch("feature")?;
        repo.create_and_commit_file("on-branch.md")?;
        let before = files_in_scope(CLIScope::Branch, &repo, &Ignores::empty())?;
        // a tool removes the file
        std::fs::remove_file(repo.file_path("on-branch.md")).unwrap();
        let have = reload_files_in_scope(before, Some(&repo), &Ignores::empty());
        let want = FilesInScope::Changes(FileChanges(vec![FileChange {
            file: "on-branch.md".into(),
            change: Removed,
        }]));
        pretty::assert_eq!(have, want);
        Ok(())
    }
}
