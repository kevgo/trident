use crate::domain::{File, Ignores};
use ignore::WalkBuilder;
use std::path::Path;

/// all files in the workspace that aren't hidden or ignored, sorted
#[derive(Clone, Debug, Default, Eq, PartialEq)]
pub struct FilesInWorkspace(Vec<File>);

impl FilesInWorkspace {
    /// provides all files in the current directory that aren't hidden or ignored
    #[must_use]
    pub fn load(ignores: &Ignores) -> FilesInWorkspace {
        FilesInWorkspace::load_in(Path::new("./"), ignores)
    }

    /// provides all files under `dir` that aren't hidden or ignored
    #[must_use]
    pub fn load_in(dir: &Path, ignores: &Ignores) -> FilesInWorkspace {
        let mut files = Vec::new();
        let ignores = ignores.clone();
        let walk = WalkBuilder::new(dir)
            .hidden(false)
            .filter_entry(move |entry| {
                !ignores.matches_path(
                    entry.path(),
                    entry.file_type().is_some_and(|ft| ft.is_dir()),
                )
            })
            .build();
        for entry in walk {
            let Ok(entry) = entry else { continue };
            let path = entry.path();
            if path.is_file() {
                files.push(File::from(path));
            }
        }
        // sort for deterministic tool arguments and output
        files.sort_unstable();
        FilesInWorkspace(files)
    }

    /// provides the files in the workspace
    pub fn iter(&self) -> std::slice::Iter<'_, File> {
        self.0.iter()
    }
}

#[cfg(test)]
impl From<Vec<&str>> for FilesInWorkspace {
    fn from(paths: Vec<&str>) -> Self {
        let mut files: Vec<File> = paths.into_iter().map(File::from).collect();
        files.sort_unstable();
        FilesInWorkspace(files)
    }
}

impl IntoIterator for FilesInWorkspace {
    type Item = File;
    type IntoIter = std::vec::IntoIter<File>;

    fn into_iter(self) -> Self::IntoIter {
        self.0.into_iter()
    }
}

impl<'a> IntoIterator for &'a FilesInWorkspace {
    type Item = &'a File;
    type IntoIter = std::slice::Iter<'a, File>;

    fn into_iter(self) -> Self::IntoIter {
        self.0.iter()
    }
}

#[cfg(test)]
mod tests {

    mod load_in {
        use crate::domain::{File, FilesInWorkspace, Ignores};
        use std::fs;
        use std::path::Path;
        use tempfile::TempDir;

        fn make_files(dir: &TempDir, paths: &[&str]) {
            for path in paths {
                let full = dir.path().join(path);
                if let Some(parent) = full.parent() {
                    fs::create_dir_all(parent).unwrap();
                }
                fs::write(&full, "").unwrap();
            }
        }

        #[test]
        fn ignores_file() {
            let dir = TempDir::new().unwrap();
            make_files(&dir, &["main.go", "ignored.go"]);
            let ignores = Ignores::new(&["ignored.go".to_string()], Path::new("./")).unwrap();
            let have: Vec<File> = FilesInWorkspace::load_in(dir.path(), &ignores)
                .into_iter()
                .collect();
            let want = vec![File::from(dir.path().join("main.go"))];
            pretty::assert_eq!(have, want);
        }

        #[test]
        fn ignores_directory() {
            let dir = TempDir::new().unwrap();
            make_files(&dir, &["main.go", "vendor/lib.go"]);
            let ignores = Ignores::new(&["vendor/".to_string()], Path::new("./")).unwrap();
            let have: Vec<File> = FilesInWorkspace::load_in(dir.path(), &ignores)
                .into_iter()
                .collect();
            let want = vec![File::from(dir.path().join("main.go"))];
            pretty::assert_eq!(have, want);
        }
    }
}
