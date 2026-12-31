use std::fs;
use std::io::ErrorKind;
use std::path::{Component, Path, PathBuf};

#[derive(Debug, thiserror::Error, PartialEq, Eq)]
pub enum FileError {
    #[error("Type a name.")]
    Empty,
    #[error("Names cannot contain \"..\" or start with \"/\".")]
    Invalid,
    #[error("That is outside the project.")]
    Outside,
    #[error("{0} already exists.")]
    Exists(String),
    #[error("{0} no longer exists.")]
    Missing(String),
    #[error("Could not do that: {0}")]
    Io(String),
}

impl serde::Serialize for FileError {
    fn serialize<S: serde::Serializer>(&self, serializer: S) -> Result<S::Ok, S::Error> {
        serializer.serialize_str(&self.to_string())
    }
}

type FileResult<T> = Result<T, FileError>;

fn io(error: &std::io::Error) -> FileError {
    FileError::Io(error.to_string())
}

fn relative(name: &str) -> FileResult<PathBuf> {
    let name = name.trim().trim_end_matches('/');
    if name.is_empty() {
        return Err(FileError::Empty);
    }
    let path = PathBuf::from(name);
    if path.components().any(|part| !matches!(part, Component::Normal(_))) {
        return Err(FileError::Invalid);
    }
    Ok(path)
}

fn inside(root: &Path, path: &Path) -> FileResult<PathBuf> {
    let root = root.canonicalize().map_err(|error| io(&error))?;
    let real = path.canonicalize().map_err(|_| FileError::Missing(display(path)))?;
    if real.starts_with(&root) {
        Ok(real)
    } else {
        Err(FileError::Outside)
    }
}

fn display(path: &Path) -> String {
    path.file_name().map_or_else(|| path.to_string_lossy().into_owned(), |name| name.to_string_lossy().into_owned())
}

pub fn create(root: &Path, parent: &Path, name: &str, folder: bool) -> FileResult<PathBuf> {
    let parent = inside(root, parent)?;
    if !parent.is_dir() {
        return Err(FileError::Invalid);
    }
    let target = parent.join(relative(name)?);
    if target.exists() {
        return Err(FileError::Exists(display(&target)));
    }
    if folder {
        fs::create_dir_all(&target).map_err(|error| io(&error))?;
    } else {
        if let Some(dir) = target.parent() {
            fs::create_dir_all(dir).map_err(|error| io(&error))?;
        }
        fs::OpenOptions::new().write(true).create_new(true).open(&target).map_err(|error| match error.kind() {
            ErrorKind::AlreadyExists => FileError::Exists(display(&target)),
            _ => io(&error),
        })?;
    }
    inside(root, &target)
}

pub fn rename(root: &Path, path: &Path, name: &str) -> FileResult<PathBuf> {
    let source = inside(root, path)?;
    if source == root.canonicalize().map_err(|error| io(&error))? {
        return Err(FileError::Outside);
    }
    let name = relative(name)?;
    if name.components().count() != 1 {
        return Err(FileError::Invalid);
    }
    let target = source.with_file_name(&name);
    if target == source {
        return Ok(source);
    }
    let only_case = target.to_string_lossy().to_lowercase() == source.to_string_lossy().to_lowercase();
    if target.exists() && !only_case {
        return Err(FileError::Exists(display(&target)));
    }
    fs::rename(&source, &target).map_err(|error| io(&error))?;
    Ok(target)
}

pub fn remove(root: &Path, path: &Path) -> FileResult<PathBuf> {
    let target = inside(root, path)?;
    if target == root.canonicalize().map_err(|error| io(&error))? {
        return Err(FileError::Outside);
    }
    trash::delete(&target).map_err(|error| FileError::Io(error.to_string()))?;
    Ok(target)
}

#[tauri::command(async)]
pub fn create_entry(root: String, parent: String, name: String, folder: bool) -> FileResult<String> {
    create(Path::new(&root), Path::new(&parent), &name, folder).map(|path| path.to_string_lossy().into_owned())
}

#[tauri::command(async)]
pub fn rename_entry(root: String, path: String, name: String) -> FileResult<String> {
    rename(Path::new(&root), Path::new(&path), &name).map(|path| path.to_string_lossy().into_owned())
}

#[tauri::command(async)]
pub fn trash_entry(root: String, path: String) -> FileResult<String> {
    remove(Path::new(&root), Path::new(&path)).map(|path| path.to_string_lossy().into_owned())
}

#[cfg(test)]
mod tests {
    use super::*;

    fn project(name: &str) -> PathBuf {
        let root = std::env::temp_dir().join(format!("darkmatter-files-{name}-{}", std::process::id()));
        let _ = fs::remove_dir_all(&root);
        fs::create_dir_all(root.join("src")).unwrap();
        fs::write(root.join("src/App.vue"), "app").unwrap();
        root.canonicalize().unwrap()
    }

    #[test]
    fn creates_files_and_the_folders_in_their_path() {
        let root = project("create");
        let made = create(&root, &root.join("src"), "components/cart/Cart.vue", false).unwrap();
        assert_eq!(made, root.join("src/components/cart/Cart.vue"));
        assert!(made.is_file());
        assert!(create(&root, &root, "assets/", true).unwrap().is_dir());
        assert_eq!(create(&root, &root.join("src"), "App.vue", false), Err(FileError::Exists("App.vue".into())));
        assert_eq!(fs::read_to_string(root.join("src/App.vue")).unwrap(), "app");
        let _ = fs::remove_dir_all(&root);
    }

    #[test]
    fn refuses_names_that_leave_the_project() {
        let root = project("escape");
        assert_eq!(create(&root, &root, "../evil.txt", false), Err(FileError::Invalid));
        assert_eq!(create(&root, &root, "/etc/evil", false), Err(FileError::Invalid));
        assert_eq!(create(&root, &root, "  ", false), Err(FileError::Empty));
        assert_eq!(create(&root, Path::new("/tmp"), "evil.txt", false), Err(FileError::Outside));
        assert_eq!(rename(&root, &root.join("src/App.vue"), "../App.vue"), Err(FileError::Invalid));
        assert_eq!(rename(&root, &root.join("src/App.vue"), "a/b.vue"), Err(FileError::Invalid));
        assert_eq!(rename(&root, &root, "other"), Err(FileError::Outside));
        assert_eq!(remove(&root, &root), Err(FileError::Outside));
        let _ = fs::remove_dir_all(&root);
    }

    #[test]
    fn renames_without_overwriting() {
        let root = project("rename");
        fs::write(root.join("src/Other.vue"), "other").unwrap();
        assert_eq!(rename(&root, &root.join("src/App.vue"), "Other.vue"), Err(FileError::Exists("Other.vue".into())));
        let moved = rename(&root, &root.join("src/App.vue"), "Main.vue").unwrap();
        assert_eq!(fs::read_to_string(moved).unwrap(), "app");
        assert!(!root.join("src/App.vue").exists());
        let _ = fs::remove_dir_all(&root);
    }
}
