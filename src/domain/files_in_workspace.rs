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
            // This code still ignores most hidden files (all except the ".github" folder)
            // using the filter below.
            .hidden(false)
            .filter_entry(move |entry| {
                let entry_path = entry.path();
                let Some(second_component) = entry_path.components().nth(1) else {
                    // path has no second component
                    return false;
                };
                let Some(first_char) = second_component
                    .as_os_str()
                    .to_string_lossy()
                    .chars()
                    .next()
                else {
                    // second component is empty
                    return false;
                };
                if first_char == '.' {
                    // This is a hidden file.
                    // Only include the ".github" folder.
                    return entry_path.starts_with("./.github/");
                }
                // exclude files ignored in the config file
                !ignores.matches_self(entry_path, entry.file_type().is_some_and(|ft| ft.is_dir()))
            })
            .build();
        for entry in walk {
            let Ok(entry) = entry else { continue };
            let path = entry.path();
            if !path.is_file() {
                continue;
            }
            files.push(File::from(path));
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
