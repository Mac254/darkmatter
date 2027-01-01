use crate::{CommandResult, Session};
use ignore::WalkBuilder;
use serde::Serialize;
use std::path::{Path, PathBuf};
use tauri::{AppHandle, State};

const LIMIT: usize = 2000;
const ACTIONS: &[&str] = &[
    "open_file",
    "open_project",
    "switch",
    "close",
    "close_group",
    "set_look",
    "gallery_theme",
    "gallery_font",
    "gallery_download",
    "new_file",
    "save",
    "command",
    "claude",
    "review",
    "show_changes",
    "back",
    "forward",
    "moved",
    "removed",
    "split",
    "close_map",
    "show_commit",
    "open_guide",
    "extensions",
    "extension",
    "apply_extensions",
    "ready",
];

#[derive(Debug, Clone, PartialEq, Eq, Serialize)]
pub struct Entry {
    pub name: String,
    pub path: String,
    pub folder: bool,
}

pub fn list(folder: &Path) -> Vec<Entry> {
    let mut entries: Vec<Entry> = WalkBuilder::new(folder)
        .max_depth(Some(1))
        .hidden(false)
        .git_ignore(true)
        .git_global(true)
        .git_exclude(true)
        .require_git(false)
        .filter_entry(|entry| entry.file_name() != ".git")
        .build()
        .filter_map(Result::ok)
        .filter(|entry| entry.depth() == 1)
        .take(LIMIT)
        .map(|entry| Entry {
            name: entry.file_name().to_string_lossy().into_owned(),
            path: entry.path().to_string_lossy().into_owned(),
            folder: entry.file_type().is_some_and(|kind| kind.is_dir()),
        })
        .collect();
    entries.sort_by(|a, b| b.folder.cmp(&a.folder).then_with(|| a.name.to_lowercase().cmp(&b.name.to_lowercase())));
    entries
}

#[tauri::command(async)]
pub fn list_folder(path: String) -> Vec<Entry> {
    let folder = PathBuf::from(path);
    if folder.is_dir() {
        list(&folder)
    } else {
        Vec::new()
    }
}

#[tauri::command]
pub fn relaunch(app: AppHandle, root: String) {
    if Path::new(&root).is_dir() {
        let _ = std::env::set_current_dir(&root);
    }
    app.restart();
}

#[tauri::command]
pub fn ui_action(session: State<'_, Session>, name: String, args: serde_json::Value) -> CommandResult {
    if !ACTIONS.contains(&name.as_str()) {
        return Ok(());
    }
    session.with_host(|host| {
        host.exec_lua(
            "require('darkmatter.app_ui').action(...)",
            vec![name.as_str().into(), nvim_host::from_json(&args)],
        )
    })
}

#[cfg(test)]
mod tests {
    use super::*;
    use std::fs;

    #[test]
    fn lists_folders_first_and_skips_ignored_files() {
        let root = std::env::temp_dir().join(format!("darkmatter-shell-{}", std::process::id()));
        let _ = fs::remove_dir_all(&root);
        fs::create_dir_all(root.join("src")).unwrap();
        fs::create_dir_all(root.join("node_modules/pkg")).unwrap();
        fs::create_dir_all(root.join(".git")).unwrap();
        fs::write(root.join(".gitignore"), "node_modules\n*.log\n").unwrap();
        fs::write(root.join("b.ts"), "").unwrap();
        fs::write(root.join("A.md"), "").unwrap();
        fs::write(root.join("debug.log"), "").unwrap();
        let names: Vec<(String, bool)> = list(&root).into_iter().map(|entry| (entry.name, entry.folder)).collect();
        assert_eq!(
            names,
            vec![("src".into(), true), (".gitignore".into(), false), ("A.md".into(), false), ("b.ts".into(), false)]
        );
        let _ = fs::remove_dir_all(&root);
    }
}
