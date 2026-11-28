//! the files that a set of changes touches, and what happened to them

use crate::domain::File;

/// how a file was changed
#[derive(Clone, Copy, Debug, Eq, Ord, PartialEq, PartialOrd)]
pub enum ChangeType {
    /// the file was added or modified and exists in the workspace
    Changed,

    /// the file was deleted or renamed away and doesn't exist in the workspace
    Removed,
}

/// a file and how it was changed
#[derive(Clone, Debug, Eq, Ord, PartialEq, PartialOrd)]
pub struct FileChange {
    pub(crate) file: File,
    pub(crate) change: ChangeType,
}

/// a set of files and how they were changed, sorted and without duplicates
#[derive(Clone, Debug, Default, Eq, PartialEq)]
pub struct FileChanges(pub(crate) Vec<FileChange>);

impl FromIterator<(File, ChangeType)> for FileChanges {
    /// If the same file occurs several times, it counts as changed if any occurrence is.
    /// An example is a file that the index deletes and that exists as an untracked file.
    fn from_iter<I: IntoIterator<Item = (File, ChangeType)>>(iter: I) -> Self {
        let mut changes: Vec<FileChange> = iter
            .into_iter()
            .map(|(file, change)| FileChange { file, change })
            .collect();
        changes.sort_unstable();
        changes.dedup_by(|later, earlier| later.file == earlier.file);
        FileChanges(changes)
    }
}

impl FileChanges {
    /// provides whether this set contains the given file
    #[must_use]
    pub fn contains(&self, file: &File) -> bool {
        self.status(file).is_some()
    }

    /// adds the given changes, keeping the existing status of files that both contain
    #[must_use]
    pub fn merge(mut self, other: FileChanges) -> FileChanges {
        let added: Vec<FileChange> = other
            .0
            .into_iter()
            .filter(|change| !self.contains(&change.file))
            .collect();
        self.0.extend(added);
        self.0.sort_unstable();
        self
    }

    /// provides the touched files that exist in the workspace
    pub fn changed(&self) -> impl Iterator<Item = &File> {
        self.with_status(ChangeType::Changed)
    }

    /// provides the touched files that don't exist in the workspace anymore
    pub fn removed(&self) -> impl Iterator<Item = &File> {
        self.with_status(ChangeType::Removed)
    }

    #[must_use]
    pub fn is_empty(&self) -> bool {
        self.0.is_empty()
    }

    fn status(&self, file: &File) -> Option<ChangeType> {
        self.0
            .binary_search_by(|change| change.file.cmp(file))
            .ok()
            .map(|index| self.0[index].change)
    }

    fn with_status(&self, status: ChangeType) -> impl Iterator<Item = &File> {
        self.0
            .iter()
            .filter(move |change| change.change == status)
            .map(|change| &change.file)
    }
}

#[cfg(test)]
mod tests {
    use super::ChangeType::{Changed, Removed};
    use super::{FileChange, FileChanges};
    use crate::domain::File;

    #[test]
    fn from_iter_prefers_changed_for_duplicates() {
        let have: FileChanges = vec![
            (File::from("b.md"), Removed),
            (File::from("a.md"), Removed),
            (File::from("b.md"), Changed),
            (File::from("a.md"), Removed),
        ]
        .into_iter()
        .collect();
        let want = FileChanges(vec![
            FileChange {
                file: "a.md".into(),
                change: Removed,
            },
            FileChange {
                file: "b.md".into(),
                change: Changed,
            },
        ]);
        pretty::assert_eq!(have, want);
    }

    #[test]
    fn contains() {
        let changes = FileChanges(vec![
            FileChange {
                file: "a.md".into(),
                change: Changed,
            },
            FileChange {
                file: "b.md".into(),
                change: Changed,
            },
        ]);
        assert!(changes.contains(&File::from("a.md")));
        assert!(changes.contains(&File::from("b.md")));
        assert!(!changes.contains(&File::from("c.md")));
    }

    #[test]
    fn merge_keeps_own_status() {
        let own: FileChanges = vec![(File::from("b.md"), Removed), (File::from("c.md"), Changed)]
            .into_iter()
            .collect();
        let other = FileChanges(vec![
            FileChange {
                file: "a.md".into(),
                change: Changed,
            },
            FileChange {
                file: "b.md".into(),
                change: Changed,
            },
        ]);
        let have = own.merge(other);
        let want = FileChanges(vec![
            FileChange {
                file: "a.md".into(),
                change: Changed,
            },
            FileChange {
                file: "b.md".into(),
                change: Removed,
            },
            FileChange {
                file: "c.md".into(),
                change: Changed,
            },
        ]);
        pretty::assert_eq!(have, want);
    }

    #[test]
    fn empty() {
        assert!(FileChanges(vec![]).is_empty());
    }
}
