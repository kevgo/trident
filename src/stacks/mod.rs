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

    mod group {
        use crate::domain::{DetectedStack, DetectedStacks, FilesInWorkspace, FilesVec};
        use crate::stacks::group;
        use crate::stacks::{Go, Json, JsonC, Markdown, Unknown};

        #[test]
        fn no_files() {
            let stacks = group(FilesInWorkspace::default());
            assert!(stacks.is_empty());
        }

        #[test]
        fn detects_multiple_stacks() {
            let files = FilesInWorkspace::from(vec![
                "main.go",
                "config.json",
                "README.md",
                "archive.tar",
                "trident.jsonc",
            ]);
            let have = group(files);
            let want = DetectedStacks::new(vec![
                DetectedStack {
                    stack: Box::new(Go {}),
                    files: FilesVec::from(vec!["main.go"]),
                },
                DetectedStack {
                    stack: Box::new(Json {}),
                    files: FilesVec::from(vec!["config.json"]),
                },
                DetectedStack {
                    stack: Box::new(JsonC {}),
                    files: FilesVec::from(vec!["trident.jsonc"]),
                },
                DetectedStack {
                    stack: Box::new(Markdown {}),
                    files: FilesVec::from(vec!["README.md"]),
                },
                DetectedStack {
                    stack: Box::new(Unknown {}),
                    files: FilesVec::from(vec!["archive.tar"]),
                },
            ]);
            pretty::assert_eq!(have, want);
        }

        #[test]
        fn nested_directories() {
            let have = group(FilesInWorkspace::from(vec!["src/nested/deep/main.go"]));
            let want = DetectedStacks::new(vec![DetectedStack {
                stack: Box::new(Go {}),
                files: FilesVec::from(vec!["src/nested/deep/main.go"]),
            }]);
            pretty::assert_eq!(have, want);
        }
    }
}
