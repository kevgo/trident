use crate::domain::{
    DetectedStacks, File, FileChanges, FilesInScope, FilesInWorkspace, Ignores, StackType,
};
use crate::stacks;
use ahash::AHashSet;
use std::path::Path;

/// the files that a lint run processes, grouped by stack
///
/// Removing a file can break other files in its stack, for example the ones importing it.
/// Stacks that the scope removes files from therefore lint all their files in the workspace.
#[derive(Debug, Default, Eq, PartialEq)]
pub struct FilesToLint(DetectedStacks);

impl FilesToLint {
    /// provides the files to lint for the given scope
    #[must_use]
    pub fn from_files(scope: &FilesInScope, ignores: &Ignores) -> FilesToLint {
        FilesToLint::from_files_in(scope, Path::new("./"), ignores)
    }

    /// provides the files to lint for the given scope, looking for the files of stacks with removed files under `dir`
    // TODO: consume the FilesInScope here to avoid cloning
    #[must_use]
    pub fn from_files_in(scope: &FilesInScope, dir: &Path, ignores: &Ignores) -> FilesToLint {
        match scope {
            FilesInScope::All(workspace) => FilesToLint(stacks::group(workspace.iter().cloned())),
            FilesInScope::Changes(changes) => FilesToLint::from_changes_in(changes, dir, ignores),
        }
    }

    /// provides the changed files that aren't ignored,
    /// plus all files under `dir` of the stacks that the changes remove files from
    // TODO: consume the FilesInScope here to avoid cloning
    fn from_changes_in(changes: &FileChanges, dir: &Path, ignores: &Ignores) -> FilesToLint {
        let not_ignored = |file: &&File| !ignores.matches_self_or_parent(file.as_ref());
        let mut files: Vec<File> = changes.changed().filter(not_ignored).cloned().collect();
        let stacks_with_removed_files: AHashSet<StackType> = changes
            .removed()
            .filter(not_ignored)
            .filter_map(stacks::stack_type_of)
            .collect();
        if !stacks_with_removed_files.is_empty() {
            let workspace = stacks::group(FilesInWorkspace::load_in(dir, ignores));
            files.extend(
                workspace
                    .into_iter()
                    .filter(|stack| stacks_with_removed_files.contains(&stack.stack.stack_type()))
                    .flat_map(|stack| stack.files),
            );
            files.sort_unstable();
            files.dedup();
        }
        FilesToLint(stacks::group(files))
    }

    /// provides the stacks to lint and their files
    #[must_use]
    pub fn stacks(&self) -> &DetectedStacks {
        &self.0
    }
}

#[cfg(test)]
mod tests {
    use super::FilesToLint;
    use crate::domain::{File, FileChanges, FileStatus, FilesInScope, Ignores};
    use big_s::S;
    use std::fs;
    use std::path::Path;
    use tempfile::TempDir;

    /// the scope consisting of the given changed and removed files
    fn changes(changed: &[&str], removed: &[&str]) -> FilesInScope {
        let changes: FileChanges = changed
            .iter()
            .map(|file| (File::from(*file), FileStatus::Changed))
            .chain(
                removed
                    .iter()
                    .map(|file| (File::from(*file), FileStatus::Removed)),
            )
            .collect();
        FilesInScope::Changes(changes)
    }

    fn file_names(files: &FilesToLint) -> Vec<String> {
        let mut names: Vec<String> = files
            .stacks()
            .into_iter()
            .flat_map(|stack| stack.files.iter().map(ToString::to_string))
            .collect();
        names.sort();
        names
    }

    #[test]
    fn no_removed_files() {
        let dir = TempDir::new().unwrap();
        fs::write(dir.path().join("other.md"), "").unwrap();
        let scope = changes(&["changed.md"], &[]);
        let have = FilesToLint::from_files_in(&scope, dir.path(), &Ignores::empty());
        pretty::assert_eq!(file_names(&have), vec!["changed.md"]);
    }

    #[test]
    fn adds_all_files_of_the_removed_stack_only() {
        let dir = TempDir::new().unwrap();
        let in_stack = dir.path().join("in_stack.md");
        fs::write(&in_stack, "").unwrap();
        fs::write(dir.path().join("other_stack.py"), "").unwrap();
        let scope = changes(&["changed.toml"], &["removed.md"]);
        let have = FilesToLint::from_files_in(&scope, dir.path(), &Ignores::empty());
        let mut want = vec![
            in_stack.to_string_lossy().to_string(),
            "changed.toml".to_string(),
        ];
        want.sort();
        pretty::assert_eq!(file_names(&have), want);
    }

    #[test]
    fn keeps_changed_files_not_discoverable_in_the_workspace() {
        let dir = TempDir::new().unwrap();
        let scope = changes(&[".hidden/changed.md"], &["removed.md"]);
        let have = FilesToLint::from_files_in(&scope, dir.path(), &Ignores::empty());
        pretty::assert_eq!(file_names(&have), vec![".hidden/changed.md"]);
    }

    #[test]
    fn removed_stack_without_remaining_files() {
        let dir = TempDir::new().unwrap();
        fs::write(dir.path().join("other_stack.py"), "").unwrap();
        let scope = changes(&[], &["removed.md"]);
        let have = FilesToLint::from_files_in(&scope, dir.path(), &Ignores::empty());
        assert!(have.stacks().is_empty());
    }

    #[test]
    fn ignored_removed_file_does_not_add_its_stack() {
        let dir = TempDir::new().unwrap();
        fs::write(dir.path().join("other.md"), "").unwrap();
        let scope = changes(&[], &["ignored.md"]);
        let ignores = Ignores::new(&[S("ignored.md")], Path::new("./")).unwrap();
        let have = FilesToLint::from_files_in(&scope, dir.path(), &ignores);
        assert!(have.stacks().is_empty());
    }

    #[test]
    fn skips_ignored_changed_files() {
        let dir = TempDir::new().unwrap();
        let scope = changes(&["kept.md", "ignored.md"], &[]);
        let ignores = Ignores::new(&[S("ignored.md")], Path::new("./")).unwrap();
        let have = FilesToLint::from_files_in(&scope, dir.path(), &ignores);
        pretty::assert_eq!(file_names(&have), vec!["kept.md"]);
    }
}
