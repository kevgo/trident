use std::fmt::Display;
use std::ops::Deref;
use std::path::{Path, PathBuf};

/// An OS path that is guaranteed to be in the normalized form,
/// i.e. has the leading "./" that the burntsushi libraries return stripped
#[derive(Clone, Debug, Eq, Hash, Ord, PartialEq, PartialOrd)]
pub struct File(String);

impl File {
    #[must_use]
    pub fn as_str(&self) -> &str {
        &self.0
    }

    #[must_use]
    pub fn starts_with(&self, prefix: &str) -> bool {
        self.0.starts_with(prefix)
    }
}

impl AsRef<Path> for File {
    fn as_ref(&self) -> &Path {
        Path::new(&self.0)
    }
}

impl AsRef<String> for File {
    fn as_ref(&self) -> &String {
        &self.0
    }
}

impl Deref for File {
    type Target = str;

    fn deref(&self) -> &Self::Target {
        &self.0
    }
}

impl Display for File {
    fn fmt(&self, f: &mut std::fmt::Formatter<'_>) -> std::fmt::Result {
        f.write_str(self.as_str())
    }
}

impl From<&Path> for File {
    fn from(path: &Path) -> Self {
        Self::from(path.to_string_lossy().as_ref())
    }
}

impl From<PathBuf> for File {
    fn from(path: PathBuf) -> Self {
        let path: &Path = path.as_ref();
        File::from(path)
    }
}

impl From<String> for File {
    fn from(text: String) -> Self {
        File(text)
    }
}

impl From<&String> for File {
    fn from(path: &String) -> Self {
        Self::from(path.as_str())
    }
}

impl From<&str> for File {
    fn from(path: &str) -> Self {
        let stripped = path.strip_prefix("./").unwrap_or(path);
        Self(stripped.to_string())
    }
}

impl From<File> for String {
    fn from(path: File) -> Self {
        path.0
    }
}

impl From<&File> for String {
    fn from(path: &File) -> Self {
        path.0.clone()
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn from_path() {
        let tests = maplit::hashmap! {
            "./test.txt" => "test.txt",
            "test.txt" => "test.txt",
            "/test.txt" => "/test.txt",
            "//test.txt" => "//test.txt",
            "test.txt/" => "test.txt/",
            "foo/bar.txt" => "foo/bar.txt",
        };
        for (give, want) in tests {
            let have = File::from(give);
            assert_eq!(have, want.into());
        }
    }
}
