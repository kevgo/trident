use crate::domain::{DetectedStacks, FileChanges, FilesInScope, Ignores};
use crate::stacks;

/// the files that a fix run processes, grouped by stack
///
/// These are only files that exist in the workspace, since tools cannot fix removed files.
#[derive(Debug, Default, Eq, PartialEq)]
pub struct FilesToFix(DetectedStacks);

impl FilesToFix {
    /// provides the files to fix for the given scope
    #[must_use]
    pub fn from_files(scope: &FilesInScope, ignores: &Ignores) -> FilesToFix {
        match scope {
            FilesInScope::All(workspace) => FilesToFix(stacks::group(workspace.iter().cloned())),
            FilesInScope::Changes(changes) => FilesToFix::from_changes(changes, ignores),
        }
    }

    /// provides the changed files that aren't ignored
    #[must_use]
    pub fn from_changes(changes: &FileChanges, ignores: &Ignores) -> FilesToFix {
        let files = changes
            .changed()
            .filter(|file| !ignores.matches_path_or_parent(file.as_ref()))
            .cloned();
        FilesToFix(stacks::group(files))
    }

    /// provides the stacks to fix and their files
    #[must_use]
    pub fn stacks(&self) -> &DetectedStacks {
        &self.0
    }
}

#[cfg(test)]
mod tests {
    use super::FilesToFix;
    use crate::domain::{ChangeType, File, FileChange, FileChanges, Ignores};
    use big_s::S;
    use std::path::Path;

    fn file_names(files: &FilesToFix) -> Vec<String> {
        let mut names: Vec<String> = files
            .stacks()
            .into_iter()
            .flat_map(|stack| stack.files.iter().map(ToString::to_string))
            .collect();
        names.sort();
        names
    }

    #[test]
    fn skips_removed_files() {
        let changes: FileChanges = vec![
            (File::from("changed.md"), ChangeType::Changed),
            (File::from("removed.md"), ChangeType::Removed),
        ]
        .into_iter()
        .collect();
        let have = FilesToFix::from_changes(&changes, &Ignores::empty());
        pretty::assert_eq!(file_names(&have), vec!["changed.md"]);
    }

    #[test]
    fn only_removed_files() {
        let changes: FileChanges = vec![(File::from("removed.md"), ChangeType::Removed)]
            .into_iter()
            .collect();
        let have = FilesToFix::from_changes(&changes, &Ignores::empty());
        assert!(have.stacks().is_empty());
    }

    #[test]
    fn skips_ignored_files() {
        let changes = FileChanges(vec![
            FileChange {
                file: "a.md".into(),
                change: ChangeType::Changed,
            },
            FileChange {
                file: "b.md".into(),
                change: ChangeType::Changed,
            },
        ]);
        let ignores = Ignores::new(&[S("b.md")], Path::new("./")).unwrap();
        let have = FilesToFix::from_changes(&changes, &ignores);
        pretty::assert_eq!(file_names(&have), vec!["a.md"]);
    }
}
