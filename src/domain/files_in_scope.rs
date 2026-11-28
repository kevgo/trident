use crate::domain::{FileChanges, FilesInWorkspace};

/// the files that the scope of a command covers
#[derive(Debug, Eq, PartialEq)]
pub enum FilesInScope {
    /// the scope covers all files in the workspace
    All(FilesInWorkspace),

    /// the scope covers the files that these changes touch
    Changes(FileChanges),
}
