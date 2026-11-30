use crate::domain::{File, FileChanges, FilesInScope, Ignores, StackType};
use crate::stacks;

/// the stacks whose tests a command runs
///
/// A stack gets tested when the scope changes or removes files of it.
/// This includes stacks whose last file the scope removes,
/// since their tests might still reference the removed files.
#[derive(Debug, Default, Eq, PartialEq)]
pub struct StacksToTest(Vec<StackType>);

impl StacksToTest {
    /// provides the stacks to test for the given scope
    #[must_use]
    pub fn from_files(files: &FilesInScope, ignores: &Ignores) -> StacksToTest {
        let mut result = StacksToTest::default();
        match files {
            FilesInScope::All(workspace) => result.add_files(workspace.iter()),
            FilesInScope::Changes(changes) => {
                result.add_files(not_ignored(changes.changed(), ignores));
                result.add_removed(changes, ignores);
            }
        }
        result
    }

    /// adds the stacks of the files that the given changes remove
    ///
    /// Use this to test the stacks of removed files
    /// when the scope covers all files in the workspace, which doesn't contain them.
    pub fn add_removed(&mut self, changes: &FileChanges, ignores: &Ignores) {
        self.add_files(not_ignored(changes.removed(), ignores));
    }

    /// provides the types of the stacks to test
    pub fn stack_types(&self) -> impl Iterator<Item = StackType> {
        self.0.iter().copied()
    }

    fn add_files<'a>(&mut self, files: impl Iterator<Item = &'a File>) {
        let all_stacks = stacks::all();
        for file in files {
            if let Some(stack) = all_stacks.iter().find(|stack| stack.matches(file.as_ref())) {
                self.add(stack.stack_type());
            }
        }
    }

    fn add(&mut self, stack_type: StackType) {
        if !self.0.contains(&stack_type) {
            self.0.push(stack_type);
        }
    }
}

impl FromIterator<StackType> for StacksToTest {
    fn from_iter<I: IntoIterator<Item = StackType>>(iter: I) -> Self {
        let mut result = StacksToTest::default();
        for stack_type in iter {
            result.add(stack_type);
        }
        result
    }
}

/// provides the given files that aren't ignored
fn not_ignored<'a>(
    files: impl Iterator<Item = &'a File>,
    ignores: &Ignores,
) -> impl Iterator<Item = &'a File> {
    files.filter(|file| !ignores.matches_path_or_parent(file.as_ref()))
}

#[cfg(test)]
mod tests {
    use super::StacksToTest;
    use crate::domain::ChangeType::{Changed, Removed};
    use crate::domain::{
        FileChange, FileChanges, FilesInScope, FilesInWorkspace, Ignores, StackType,
    };
    use big_s::S;
    use std::fs;
    use std::path::Path;
    use tempfile::TempDir;

    fn stack_types(stacks: &StacksToTest) -> Vec<StackType> {
        stacks.stack_types().collect()
    }

    #[test]
    fn stacks_of_changed_files() {
        let scope = FilesInScope::Changes(FileChanges(vec![
            FileChange {
                file: "main.rs".into(),
                change: Changed,
            },
            FileChange {
                file: "one.md".into(),
                change: Changed,
            },
            FileChange {
                file: "two.md".into(),
                change: Changed,
            },
        ]));
        let have = StacksToTest::from_files(&scope, &Ignores::empty());
        pretty::assert_eq!(
            stack_types(&have),
            vec![StackType::Rust, StackType::Markdown]
        );
    }

    #[test]
    fn stacks_of_removed_files() {
        let scope = FilesInScope::Changes(FileChanges(vec![
            FileChange {
                file: "changed.md".into(),
                change: Changed,
            },
            FileChange {
                file: "removed.rs".into(),
                change: Removed,
            },
        ]));
        let have = StacksToTest::from_files(&scope, &Ignores::empty());
        pretty::assert_eq!(
            stack_types(&have),
            vec![StackType::Markdown, StackType::Rust]
        );
    }

    #[test]
    fn skips_ignored_files() {
        let scope = FilesInScope::Changes(FileChanges(vec![
            FileChange {
                file: "vendor/changed.md".into(),
                change: Changed,
            },
            FileChange {
                file: "vendor/removed.rs".into(),
                change: Removed,
            },
        ]));
        let ignores = Ignores::new(&[S("vendor/")], Path::new("./")).unwrap();
        let have = StacksToTest::from_files(&scope, &ignores);
        pretty::assert_eq!(stack_types(&have), vec![]);
    }

    #[test]
    fn all_files_in_the_workspace() {
        let dir = TempDir::new().unwrap();
        fs::write(dir.path().join("main.rs"), "").unwrap();
        let scope = FilesInScope::All(FilesInWorkspace::load_in(dir.path(), &Ignores::empty()));
        let have = StacksToTest::from_files(&scope, &Ignores::empty());
        pretty::assert_eq!(stack_types(&have), vec![StackType::Rust]);
    }

    #[test]
    fn add_removed_adds_only_the_stacks_of_removed_files() {
        let mut stacks: StacksToTest = [StackType::Markdown].into_iter().collect();
        let changes = FileChanges(vec![
            FileChange {
                file: "changed.py".into(),
                change: Changed,
            },
            FileChange {
                file: "ignored.ts".into(),
                change: Removed,
            },
            FileChange {
                file: "removed.md".into(),
                change: Removed,
            },
            FileChange {
                file: "removed.rs".into(),
                change: Removed,
            },
        ]);
        let ignores = Ignores::new(&[S("ignored.ts")], Path::new("./")).unwrap();
        stacks.add_removed(&changes, &ignores);
        pretty::assert_eq!(
            stack_types(&stacks),
            vec![StackType::Markdown, StackType::Rust]
        );
    }
}
