mod css;
mod cucumber;
mod dockerfile;
mod go;
mod json;
mod jsonc;
mod markdown;
mod python;
mod rust;
mod shell;
mod sql;
mod toml;
mod typescript;
mod unknown;
mod yml;

use crate::domain::{DetectedStack, DetectedStacks, File, Stack, StackType};
pub use css::Css;
pub use cucumber::Cucumber;
pub use dockerfile::Dockerfile;
pub use go::Go;
pub use json::Json;
pub use jsonc::JsonC;
pub use markdown::Markdown;
pub use python::Python;
pub use rust::Rust;
pub use shell::Shell;
pub use sql::Sql;
pub use toml::Toml;
pub use typescript::Typescript;
pub use unknown::Unknown;
pub use yml::Yml;

/// provides all stacks that Trident supports
#[must_use]
pub fn all() -> Vec<Box<dyn Stack>> {
    vec![
        // keep-sorted start
        Box::new(Css {}),
        Box::new(Cucumber {}),
        Box::new(Dockerfile {}),
        Box::new(Go {}),
        Box::new(Json {}),
        Box::new(JsonC {}),
        Box::new(Markdown {}),
        Box::new(Python {}),
        Box::new(Rust {}),
        Box::new(Shell {}),
        Box::new(Sql {}),
        Box::new(Toml {}),
        Box::new(Typescript {}),
        Box::new(Yml {}),
        // keep-sorted end
        Box::new(Unknown {}),
    ]
}

/// provides the type of the stack that the given file belongs to
#[must_use]
pub fn stack_type_of(file: &File) -> Option<StackType> {
    all()
        .into_iter()
        .find(|stack| stack.matches(file.as_ref()))
        .map(|stack| stack.stack_type())
}

/// groups the given files into the stacks they belong to
#[must_use]
pub fn group(files: impl IntoIterator<Item = File>) -> DetectedStacks {
    let all_stacks = all();
    let mut stack_files: Vec<Vec<File>> = vec![Vec::new(); all_stacks.len()];
    for file in files {
        if let Some(index) = all_stacks
            .iter()
            .position(|stack| stack.matches(file.as_ref()))
        {
            stack_files[index].push(file);
        }
    }
    let result = all_stacks
        .into_iter()
        .zip(stack_files)
        .filter(|(_, files)| !files.is_empty())
        .map(|(stack, files)| DetectedStack {
            stack,
            files: files.into_iter().collect(),
        })
        .collect();
    DetectedStacks::new(result)
}

#[cfg(test)]
mod tests {

    mod discover {
        use crate::domain::{
            DetectedStack, DetectedStacks, File, Files, FilesInWorkspace, Ignores,
        };
        use crate::stacks::group;
        use crate::stacks::{Go, Json, JsonC, Markdown, Unknown};
        use std::fs;
        use std::path::Path;
        use tempfile::TempDir;

        /// the stacks of all files under `dir`
        fn discover_all_in(dir: &Path, ignores: &Ignores) -> DetectedStacks {
            group(FilesInWorkspace::load_in(dir, ignores))
        }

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
        fn empty_directory() {
            let dir = TempDir::new().unwrap();
            let stacks = discover_all_in(dir.path(), &Ignores::empty());
            assert!(stacks.is_empty());
        }

        #[test]
        fn detects_multiple_stacks() {
            let dir = TempDir::new().unwrap();
            make_files(
                &dir,
                &[
                    "main.go",
                    "config.json",
                    "README.md",
                    "archive.tar",
                    "trident.jsonc",
                ],
            );
            let have = discover_all_in(dir.path(), &Ignores::empty());
            let root = dir.path();
            let want = DetectedStacks::new(vec![
                DetectedStack {
                    stack: Box::new(Go {}),
                    files: Files::from_iter([File::from(root.join("main.go"))]),
                },
                DetectedStack {
                    stack: Box::new(Json {}),
                    files: Files::from_iter([File::from(root.join("config.json"))]),
                },
                DetectedStack {
                    stack: Box::new(JsonC {}),
                    files: Files::from_iter([File::from(root.join("trident.jsonc"))]),
                },
                DetectedStack {
                    stack: Box::new(Markdown {}),
                    files: Files::from_iter([File::from(root.join("README.md"))]),
                },
                DetectedStack {
                    stack: Box::new(Unknown {}),
                    files: Files::from_iter([File::from(root.join("archive.tar"))]),
                },
            ]);
            pretty::assert_eq!(have, want);
        }

        #[test]
        fn nested_directories() {
            #[cfg(not(windows))]
            let nested = "src/nested/deep/main.go";
            #[cfg(windows)]
            let nested = "src\\nested\\deep\\main.go";

            let dir = TempDir::new().unwrap();
            make_files(&dir, &[nested]);
            let have = discover_all_in(dir.path(), &Ignores::empty());
            let root = dir.path();
            let want = DetectedStacks::new(vec![DetectedStack {
                stack: Box::new(Go {}),
                files: Files::from_iter([File::from(root.join(nested))]),
            }]);
            pretty::assert_eq!(have, want);
        }

        #[test]
        fn ignores_file() {
            let dir = TempDir::new().unwrap();
            make_files(&dir, &["main.go", "ignored.go"]);
            let ignores = Ignores::new(&["ignored.go".to_string()], Path::new("./")).unwrap();
            let have = discover_all_in(dir.path(), &ignores);
            let root = dir.path();
            let want = DetectedStacks::new(vec![DetectedStack {
                stack: Box::new(Go {}),
                files: Files::from_iter([File::from(root.join("main.go"))]),
            }]);
            pretty::assert_eq!(have, want);
        }

        #[test]
        fn ignores_directory() {
            let dir = TempDir::new().unwrap();
            make_files(&dir, &["main.go", "vendor/lib.go"]);
            let ignores = Ignores::new(&["vendor/".to_string()], Path::new("./")).unwrap();
            let have = discover_all_in(dir.path(), &ignores);
            let root = dir.path();
            let want = DetectedStacks::new(vec![DetectedStack {
                stack: Box::new(Go {}),
                files: Files::from_iter([File::from(root.join("main.go"))]),
            }]);
            pretty::assert_eq!(have, want);
        }
    }
}
