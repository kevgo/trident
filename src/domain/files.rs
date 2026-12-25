use crate::domain::{File, Ignores};
use std::path::PathBuf;

/// a list of files that a tool should process
#[derive(Clone, Debug, Default, PartialEq, Eq)]
pub struct Files(Vec<File>);

impl Files {
    /// provides whether this list contains a file with the given path
    #[must_use]
    pub fn contains(&self, file: &str) -> bool {
        self.0.iter().any(|own| own.as_str() == file)
    }

    /// provides whether this list contains the given file
    #[must_use]
    pub fn contains_file(&self, file: &File) -> bool {
        self.0.contains(file)
    }

    /// provides the files in this list that aren't in the given ignore list
    #[must_use]
    pub fn except(&self, ignores: &Ignores) -> Files {
        self.0
            .iter()
            .filter(|file| !ignores.matches_path_or_parent(file.as_ref()))
            .cloned()
            .collect()
    }

    #[must_use]
    pub fn into_strings(self) -> Vec<String> {
        self.0.into_iter().map(|file| file.to_string()).collect()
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
    pub fn strip_relative_prefixes(self) -> Files {
        Files(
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

impl FromIterator<File> for Files {
    fn from_iter<I: IntoIterator<Item = File>>(iter: I) -> Self {
        Self(iter.into_iter().collect())
    }
}

impl From<Vec<File>> for Files {
    fn from(files: Vec<File>) -> Self {
        Files(files)
    }
}

impl From<Vec<PathBuf>> for Files {
    fn from(paths: Vec<PathBuf>) -> Self {
        paths.into_iter().map(File::from).collect()
    }
}

#[cfg(test)]
impl From<Vec<&str>> for Files {
    fn from(paths: Vec<&str>) -> Self {
        paths.into_iter().map(File::from).collect()
    }
}

impl IntoIterator for Files {
    type Item = File;
    type IntoIter = std::vec::IntoIter<File>;

    fn into_iter(self) -> Self::IntoIter {
        self.0.into_iter()
    }
}

impl<'a> IntoIterator for &'a Files {
    type Item = &'a File;
    type IntoIter = std::slice::Iter<'a, File>;

    fn into_iter(self) -> Self::IntoIter {
        self.0.iter()
    }
}

#[cfg(test)]
mod tests {

    mod except {
        use crate::domain::{Files, Ignores};
        use big_s::S;
        use std::path::Path;

        #[test]
        fn matching_removes() {
            let files = Files::from(vec!["a.rs", "b.rs", "c.rs"]);
            let ignores = Ignores::new(&[S("b.rs")], Path::new("./")).unwrap();
            let have = files.except(&ignores);
            let want = Files::from(vec!["a.rs", "c.rs"]);
            assert_eq!(have, want);
        }

        #[test]
        fn empty_ignores() {
            let files = Files::from(vec!["a.rs", "b.rs"]);
            let have = files.except(&Ignores::empty());
            assert_eq!(have, files);
        }

        #[test]
        fn remove_all() {
            let files = Files::from(vec!["a.rs", "b.rs"]);
            let ignores = Ignores::new(&[S("a.rs"), S("b.rs")], Path::new("./")).unwrap();
            let have = files.except(&ignores);
            assert_eq!(have, Files::default());
        }

        #[test]
        fn non_matching_ignores() {
            let files = Files::from(vec!["a.rs", "b.rs"]);
            let ignores = Ignores::new(&[S("c.rs")], Path::new("./")).unwrap();
            let have = files.except(&ignores);
            assert_eq!(have, files);
        }

        #[test]
        fn empty_files() {
            let ignores = Ignores::new(&[S("a.rs")], Path::new("./")).unwrap();
            let have = Files::default().except(&ignores);
            assert_eq!(have, Files::default());
        }

        #[test]
        fn glob_extension() {
            let files = Files::from(vec!["a.rs", "b.rs", "c.toml"]);
            let ignores = Ignores::new(&[S("*.rs")], Path::new("./")).unwrap();
            let have = files.except(&ignores);
            assert_eq!(have, Files::from(vec!["c.toml"]));
        }

        #[test]
        fn glob_extension_matches_nested() {
            let files = Files::from(vec!["a.rs", "src/b.rs", "src/nested/c.rs", "readme.md"]);
            let ignores = Ignores::new(&[S("*.rs")], Path::new("./")).unwrap();
            let have = files.except(&ignores);
            assert_eq!(have, Files::from(vec!["readme.md"]));
        }

        #[test]
        fn glob_recursive() {
            let files = Files::from(vec![
                "style.css",
                "style.min.css",
                "dist/app.min.css",
                "dist/app.css",
            ]);
            let ignores = Ignores::new(&[S("**/*.min.css")], Path::new("./")).unwrap();
            let have = files.except(&ignores);
            assert_eq!(have, Files::from(vec!["style.css", "dist/app.css"]));
        }

        #[test]
        fn glob_directory() {
            let files = Files::from(vec!["main.rs", "vendor/lib.rs", "vendor/nested/foo.rs"]);
            let ignores = Ignores::new(&[S("vendor/")], Path::new("./")).unwrap();
            let have = files.except(&ignores);
            assert_eq!(have, Files::from(vec!["main.rs"]));
        }

        #[test]
        fn glob_single_directory() {
            let files = Files::from(vec!["a.rs", "src/a.rs", "src/nested/a.rs"]);
            let ignores = Ignores::new(&[S("src/*.rs")], Path::new("./")).unwrap();
            let have = files.except(&ignores);
            assert_eq!(have, Files::from(vec!["a.rs", "src/nested/a.rs"]));
        }
    }

    mod strip_relative_prefixes {
        use super::super::{File, Files};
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
                let give = Files(vec![File::from(give.to_string())]);
                let have = give.strip_relative_prefixes();
                let want = Files(vec![File::from(want.to_string())]);
                pretty::assert_eq!(have, want);
            }
        }
    }
}
