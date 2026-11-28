use crate::domain::Result;
use crate::domain::{ChangeType, FileChanges};
use crate::git::Repo;
use crate::git::status::Record;

impl Repo {
    /// provides the files that uncommitted changes touch (staged, unstaged, and untracked)
    /// and whether they still exist in the workspace
    pub(crate) fn uncommitted_changes(&self) -> Result<FileChanges> {
        Ok(self
            .status(&["--untracked-files=all"])?
            .records()
            .filter(Record::is_change)
            .map(|record| {
                let status = if record.is_removed() {
                    ChangeType::Removed
                } else {
                    ChangeType::Changed
                };
                (record.path.into(), status)
            })
            .collect())
    }
}

#[cfg(test)]
mod tests {
    use crate::domain::ChangeType::{Changed, Removed};
    use crate::domain::{FileChange, FileChanges, Result};
    use crate::git::GitCommandExt;
    use crate::git::Repo;
    use std::fs;
    use tempfile::TempDir;

    #[test]
    fn expands_untracked_folder_to_files() -> Result<()> {
        let dir = TempDir::new().unwrap();
        let repo = Repo::init(dir.path())?;
        let sub = repo.file_path("sub");
        fs::create_dir(&sub).unwrap();
        fs::write(sub.join("one.txt"), "one").unwrap();
        fs::write(sub.join("two.txt"), "two").unwrap();
        let have = repo.uncommitted_changes()?;
        let want = FileChanges(vec![
            FileChange {
                file: "sub/one.txt".into(),
                change: Changed,
            },
            FileChange {
                file: "sub/two.txt".into(),
                change: Changed,
            },
        ]);
        pretty::assert_eq!(have, want);
        Ok(())
    }

    #[test]
    fn includes_untracked_file_with_spaces() -> Result<()> {
        let dir = TempDir::new().unwrap();
        let repo = Repo::init(dir.path())?;
        fs::write(repo.file_path("my file.txt"), "content").unwrap();
        let have = repo.uncommitted_changes()?;
        let want = FileChanges(vec![FileChange {
            file: "my file.txt".into(),
            change: Changed,
        }]);
        pretty::assert_eq!(have, want);
        Ok(())
    }

    #[test]
    #[cfg(not(windows))] // Windows doesn't seem to support quotes in file names
    fn includes_untracked_file_with_quotes() -> Result<()> {
        let dir = TempDir::new().unwrap();
        let repo = Repo::init(dir.path())?;
        fs::write(repo.file_path("file\"quote.txt"), "hello").unwrap();
        let have = repo.uncommitted_changes()?;
        let want = FileChanges(vec![FileChange {
            file: "file\"quote.txt".into(),
            change: Changed,
        }]);
        pretty::assert_eq!(have, want);
        Ok(())
    }

    #[test]
    fn staged_rename_with_spaces() -> Result<()> {
        let dir = TempDir::new().unwrap();
        let repo = Repo::init(dir.path())?;
        repo.create_and_commit_file("old file.txt")?;
        repo.git_command()
            .args(["mv", "old file.txt", "new file.txt"])
            .run()?;
        let have = repo.uncommitted_changes()?;
        let want = FileChanges(vec![
            FileChange {
                file: "new file.txt".into(),
                change: Changed,
            },
            FileChange {
                file: "old file.txt".into(),
                change: Removed,
            },
        ]);
        pretty::assert_eq!(have, want);
        Ok(())
    }

    #[test]
    fn unstaged_deletion() -> Result<()> {
        let dir = TempDir::new().unwrap();
        let repo = Repo::init(dir.path())?;
        repo.create_and_commit_file("deleted.txt")?;
        fs::remove_file(repo.file_path("deleted.txt")).unwrap();
        let have = repo.uncommitted_changes()?;
        let want = FileChanges(vec![FileChange {
            file: "deleted.txt".into(),
            change: Removed,
        }]);
        pretty::assert_eq!(have, want);
        Ok(())
    }

    #[test]
    fn staged_deletion() -> Result<()> {
        let dir = TempDir::new().unwrap();
        let repo = Repo::init(dir.path())?;
        repo.create_and_commit_file("deleted.txt")?;
        repo.git_command()
            .args(["rm", "--quiet", "deleted.txt"])
            .run()?;
        let have = repo.uncommitted_changes()?;
        let want = FileChanges(vec![FileChange {
            file: "deleted.txt".into(),
            change: Removed,
        }]);
        pretty::assert_eq!(have, want);
        Ok(())
    }

    #[test]
    fn staged_change_then_deleted() -> Result<()> {
        let dir = TempDir::new().unwrap();
        let repo = Repo::init(dir.path())?;
        repo.create_and_commit_file("file.txt")?;
        fs::write(repo.file_path("file.txt"), "changed").unwrap();
        repo.git_command().args(["add", "file.txt"]).run()?;
        fs::remove_file(repo.file_path("file.txt")).unwrap();
        let have = repo.uncommitted_changes()?;
        let want = FileChanges(vec![FileChange {
            file: "file.txt".into(),
            change: Removed,
        }]);
        pretty::assert_eq!(have, want);
        Ok(())
    }

    #[test]
    fn removed_from_index_but_still_in_workspace() -> Result<()> {
        let dir = TempDir::new().unwrap();
        let repo = Repo::init(dir.path())?;
        repo.create_and_commit_file("file.txt")?;
        repo.git_command()
            .args(["rm", "--quiet", "--cached", "file.txt"])
            .run()?;
        let have = repo.uncommitted_changes()?;
        let want = FileChanges(vec![FileChange {
            file: "file.txt".into(),
            change: Changed,
        }]);
        pretty::assert_eq!(have, want);
        Ok(())
    }

    #[test]
    fn file_replaced_by_folder() -> Result<()> {
        let dir = TempDir::new().unwrap();
        let repo = Repo::init(dir.path())?;
        repo.create_and_commit_file("name")?;
        fs::remove_file(repo.file_path("name")).unwrap();
        fs::create_dir(repo.file_path("name")).unwrap();
        fs::write(repo.file_path("name/file.txt"), "content").unwrap();
        let have = repo.uncommitted_changes()?;
        let want = FileChanges(vec![
            FileChange {
                file: "name".into(),
                change: Removed,
            },
            FileChange {
                file: "name/file.txt".into(),
                change: Changed,
            },
        ]);
        pretty::assert_eq!(have, want);
        Ok(())
    }

    #[test]
    fn no_changes() -> Result<()> {
        let dir = TempDir::new().unwrap();
        let repo = Repo::init(dir.path())?;
        repo.create_and_commit_file("file.txt")?;
        assert!(repo.uncommitted_changes()?.is_empty());
        Ok(())
    }
}
