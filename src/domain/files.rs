use crate::domain::{File, Ignores};
use nonempty::NonEmpty;
use std::path::PathBuf;

/// a list of files that a tool should process
#[derive(Clone, Debug, Default, PartialEq, Eq)]
pub struct FilesVec(Vec<File>);

impl FilesVec {
    /// provides whether this list contains a file with the given path
    #[must_use]
    pub fn contains_str(&self, file: &str) -> bool {
        self.0.iter().any(|own| own.as_str() == file)
    }

    /// indicates whether this list contains the given file
    #[must_use]
    pub fn contains_file(&self, file: &File) -> bool {
        self.0.contains(file)
    }

    /// provides the files in this list that aren't in the given ignore list
    #[must_use]
    pub fn except(&self, ignores: &Ignores) -> FilesVec {
        self.0
            .iter()
            .filter(|file| !ignores.matches_path_or_parent(file.as_ref()))
            .cloned()
            .collect()
    }

    pub fn into_files_non_empty(self) -> Option<FilesNonEmpty> {
        NonEmpty::from_vec(self.into_vec()).map(FilesNonEmpty::from)
    }

    #[must_use]
    pub fn into_vec(self) -> Vec<File> {
        self.0
    }

    #[must_use]
    pub fn is_empty(&self) -> bool {
        self.0.is_empty()
    }

    pub fn iter(&self) -> std::slice::Iter<'_, File> {
        self.0.iter()
    }

    #[must_use]
    pub fn len(&self) -> usize {
        self.0.len()
    }

    #[must_use]
    pub fn strip_relative_prefixes(self) -> FilesVec {
        FilesVec(
            self.0
                .into_iter()
                .map(|file| {
                    if file.starts_with("./") {
                        file[2..].into()
                    } else {
                        file
                    }
                })
                .collect(),
        )
    }
}

impl FromIterator<File> for FilesVec {
    fn from_iter<I: IntoIterator<Item = File>>(iter: I) -> Self {
        Self(iter.into_iter().collect())
    }
}

impl From<Vec<File>> for FilesVec {
    fn from(files: Vec<File>) -> Self {
        FilesVec(files)
    }
}

impl From<Vec<PathBuf>> for FilesVec {
    fn from(paths: Vec<PathBuf>) -> Self {
        paths.into_iter().map(File::from).collect()
    }
}

#[cfg(test)]
impl From<Vec<&str>> for FilesVec {
    fn from(paths: Vec<&str>) -> Self {
        paths.into_iter().map(File::from).collect()
    }
}

impl IntoIterator for FilesVec {
    type Item = File;
    type IntoIter = std::vec::IntoIter<File>;

    fn into_iter(self) -> Self::IntoIter {
        self.0.into_iter()
    }
}

impl<'a> IntoIterator for &'a FilesVec {
    type Item = &'a File;
    type IntoIter = std::slice::Iter<'a, File>;

    fn into_iter(self) -> Self::IntoIter {
        self.0.iter()
    }
}

/// a list of files that a tool should process
#[derive(Clone, Debug, PartialEq, Eq)]
pub struct FilesNonEmpty(NonEmpty<File>);

impl FilesNonEmpty {
    #[must_use]
    pub fn into_strings(self) -> Vec<String> {
        self.0.into_iter().map(|file| file.to_string()).collect()
    }
}

impl From<NonEmpty<File>> for FilesNonEmpty {
    fn from(files: NonEmpty<File>) -> Self {
        FilesNonEmpty(files)
    }
}

#[cfg(test)]
mod tests {

    mod except {
        use crate::domain::{FilesVec, Ignores};
        use big_s::S;
        use std::path::Path;

        #[test]
        fn matching_removes() {
            let files = FilesVec::from(vec!["a.rs", "b.rs", "c.rs"]);
            let ignores = Ignores::new(&[S("b.rs")], Path::new("./")).unwrap();
            let have = files.except(&ignores);
            let want = FilesVec::from(vec!["a.rs", "c.rs"]);
            assert_eq!(have, want);
        }

        #[test]
        fn empty_ignores() {
            let files = FilesVec::from(vec!["a.rs", "b.rs"]);
            let have = files.except(&Ignores::empty());
            assert_eq!(have, files);
        }

        #[test]
        fn remove_all() {
            let files = FilesVec::from(vec!["a.rs", "b.rs"]);
            let ignores = Ignores::new(&[S("a.rs"), S("b.rs")], Path::new("./")).unwrap();
            let have = files.except(&ignores);
            assert_eq!(have, FilesVec::default());
        }

        #[test]
        fn non_matching_ignores() {
            let files = FilesVec::from(vec!["a.rs", "b.rs"]);
            let ignores = Ignores::new(&[S("c.rs")], Path::new("./")).unwrap();
            let have = files.except(&ignores);
            assert_eq!(have, files);
        }

        #[test]
        fn empty_files() {
            let ignores = Ignores::new(&[S("a.rs")], Path::new("./")).unwrap();
            let have = FilesVec::default().except(&ignores);
            assert_eq!(have, FilesVec::default());
        }

        #[test]
        fn glob_extension() {
            let files = FilesVec::from(vec!["a.rs", "b.rs", "c.toml"]);
            let ignores = Ignores::new(&[S("*.rs")], Path::new("./")).unwrap();
            let have = files.except(&ignores);
            assert_eq!(have, FilesVec::from(vec!["c.toml"]));
        }

        #[test]
        fn glob_extension_matches_nested() {
            let files = FilesVec::from(vec!["a.rs", "src/b.rs", "src/nested/c.rs", "readme.md"]);
            let ignores = Ignores::new(&[S("*.rs")], Path::new("./")).unwrap();
            let have = files.except(&ignores);
            assert_eq!(have, FilesVec::from(vec!["readme.md"]));
        }

        #[test]
        fn glob_recursive() {
            let files = FilesVec::from(vec![
                "style.css",
                "style.min.css",
                "dist/app.min.css",
                "dist/app.css",
            ]);
            let ignores = Ignores::new(&[S("**/*.min.css")], Path::new("./")).unwrap();
            let have = files.except(&ignores);
            assert_eq!(have, FilesVec::from(vec!["style.css", "dist/app.css"]));
        }

        #[test]
        fn glob_directory() {
            let files = FilesVec::from(vec!["main.rs", "vendor/lib.rs", "vendor/nested/foo.rs"]);
            let ignores = Ignores::new(&[S("vendor/")], Path::new("./")).unwrap();
            let have = files.except(&ignores);
            assert_eq!(have, FilesVec::from(vec!["main.rs"]));
        }

        #[test]
        fn glob_single_directory() {
            let files = FilesVec::from(vec!["a.rs", "src/a.rs", "src/nested/a.rs"]);
            let ignores = Ignores::new(&[S("src/*.rs")], Path::new("./")).unwrap();
            let have = files.except(&ignores);
            assert_eq!(have, FilesVec::from(vec!["a.rs", "src/nested/a.rs"]));
        }
    }

    mod strip_relative_prefixes {
        use super::super::{File, FilesVec};
        use maplit::hashmap;

        #[test]
        fn cases() {
            let tests = hashmap! {
                "./login.feature" => "login.feature",
                "./features/login.feature" => "features/login.feature",
                "login.feature" => "login.feature",
                "features/login.feature" => "features/login.feature",
                "./" => "",
                "../login.feature" => "../login.feature",
                "features/./login.feature" => "features/./login.feature",
                "/tmp/login.feature" => "/tmp/login.feature",
                ".hidden.feature" => ".hidden.feature",
            };
            for (give, want) in tests {
                // File::from(&str) already strips a leading "./", so construct
                // File from String to keep the prefix in place.
                let give = FilesVec(vec![File::from(give.to_string())]);
                let have = give.strip_relative_prefixes();
                let want = FilesVec(vec![File::from(want.to_string())]);
                pretty::assert_eq!(have, want);
            }
        }
    }
}
