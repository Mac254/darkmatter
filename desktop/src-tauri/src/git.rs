use serde::Serialize;
use std::path::Path;
use std::process::Command;

#[derive(Debug, Clone, PartialEq, Eq, Serialize)]
pub struct Change {
    pub path: String,
    pub from: Option<String>,
    pub staged: Option<char>,
    pub unstaged: Option<char>,
}

#[derive(Debug, Clone, Default, PartialEq, Eq, Serialize)]
pub struct Status {
    pub repository: bool,
    pub branch: Option<String>,
    pub upstream: bool,
    pub ahead: u32,
    pub behind: u32,
    pub changes: Vec<Change>,
}

fn git(root: &Path) -> Command {
    let mut command = Command::new("git");
    command
        .arg("-C")
        .arg(root)
        .env("GIT_TERMINAL_PROMPT", "0")
        .env("GIT_OPTIONAL_LOCKS", "0")
        .env("GIT_EDITOR", "true")
        .env("LC_ALL", "C");
    command
}

fn run(command: &mut Command) -> Result<String, String> {
    let output = command.output().map_err(|error| format!("Could not run git: {error}"))?;
    if output.status.success() {
        Ok(String::from_utf8_lossy(&output.stdout).into_owned())
    } else {
        let message = String::from_utf8_lossy(&output.stderr);
        let message = message.trim();
        Err(if message.is_empty() { "Git stopped without saying why.".into() } else { message.to_string() })
    }
}

fn code(letter: char) -> Option<char> {
    (letter != '.').then_some(letter)
}

pub fn parse(output: &str) -> Status {
    let mut status = Status { repository: true, ..Status::default() };
    let mut records = output.split('\0').filter(|record| !record.is_empty());
    while let Some(record) = records.next() {
        if let Some(head) = record.strip_prefix("# branch.head ") {
            status.branch = (head != "(detached)").then(|| head.to_string());
        } else if record.starts_with("# branch.upstream ") {
            status.upstream = true;
        } else if let Some(counts) = record.strip_prefix("# branch.ab ") {
            let mut parts = counts.split(' ');
            status.ahead = parts.next().and_then(|part| part.trim_start_matches('+').parse().ok()).unwrap_or(0);
            status.behind = parts.next().and_then(|part| part.trim_start_matches('-').parse().ok()).unwrap_or(0);
        } else if let Some(rest) = record.strip_prefix("1 ") {
            let fields: Vec<&str> = rest.splitn(8, ' ').collect();
            if let (Some(xy), Some(path)) = (fields.first(), fields.get(7)) {
                let mut letters = xy.chars();
                status.changes.push(Change {
                    path: (*path).to_string(),
                    from: None,
                    staged: letters.next().and_then(code),
                    unstaged: letters.next().and_then(code),
                });
            }
        } else if let Some(rest) = record.strip_prefix("2 ") {
            let fields: Vec<&str> = rest.splitn(9, ' ').collect();
            let from = records.next().map(str::to_string);
            if let (Some(xy), Some(path)) = (fields.first(), fields.get(8)) {
                let mut letters = xy.chars();
                status.changes.push(Change {
                    path: (*path).to_string(),
                    from,
                    staged: letters.next().and_then(code),
                    unstaged: letters.next().and_then(code),
                });
            }
        } else if let Some(rest) = record.strip_prefix("u ") {
            if let Some(path) = rest.splitn(10, ' ').nth(9) {
                status.changes.push(Change { path: path.to_string(), from: None, staged: None, unstaged: Some('U') });
            }
        } else if let Some(path) = record.strip_prefix("? ") {
            status.changes.push(Change { path: path.to_string(), from: None, staged: None, unstaged: Some('?') });
        }
    }
    status
}

fn checked(paths: &[String]) -> Result<(), String> {
    if paths.is_empty()
        || paths.iter().any(|path| path.is_empty() || path.starts_with('-') || Path::new(path).is_absolute())
    {
        Err("Pick a changed file.".into())
    } else {
        Ok(())
    }
}

fn has_head(root: &Path) -> bool {
    git(root).args(["rev-parse", "--verify", "--quiet", "HEAD"]).output().is_ok_and(|output| output.status.success())
}

#[tauri::command(async)]
pub fn git_status(root: String) -> Status {
    let root = Path::new(&root);
    match run(git(root).args(["status", "--porcelain=v2", "--branch", "-z", "--untracked-files=all"])) {
        Ok(output) => parse(&output),
        Err(_) => Status::default(),
    }
}

#[tauri::command(async)]
pub fn git_stage(root: String, paths: Vec<String>) -> Result<(), String> {
    checked(&paths)?;
    run(git(Path::new(&root)).args(["add", "--all", "--"]).args(&paths)).map(drop)
}

#[tauri::command(async)]
pub fn git_unstage(root: String, paths: Vec<String>) -> Result<(), String> {
    checked(&paths)?;
    let root = Path::new(&root);
    if has_head(root) {
        run(git(root).args(["restore", "--staged", "--"]).args(&paths)).map(drop)
    } else {
        run(git(root).args(["rm", "--cached", "--quiet", "-r", "--"]).args(&paths)).map(drop)
    }
}

#[tauri::command(async)]
pub fn git_commit(root: String, message: String, all: bool) -> Result<String, String> {
    let message = message.trim();
    if message.is_empty() {
        return Err("Write a message that says what changed.".into());
    }
    let root = Path::new(&root);
    if all {
        run(git(root).args(["add", "--all"]))?;
    }
    run(git(root).args(["commit", "--quiet", "--message", message]))?;
    run(git(root).args(["log", "-1", "--format=%h"])).map(|hash| hash.trim().to_string())
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn reads_branch_counts_and_every_kind_of_change() {
        let output = [
            "# branch.oid abc",
            "# branch.head main",
            "# branch.upstream origin/main",
            "# branch.ab +2 -1",
            "1 .M N... 100644 100644 100644 a b src/App.vue",
            "1 A. N... 000000 100644 100644 0 b src/new file.ts",
            "2 R. N... 100644 100644 100644 a b R100 src/Main.vue",
            "src/Old.vue",
            "u UU N... 1 2 3 4 a b c src/conflict.ts",
            "? notes.md",
            "",
        ]
        .join("\0");
        let status = parse(&output);
        assert_eq!(status.branch.as_deref(), Some("main"));
        assert!(status.upstream);
        assert_eq!((status.ahead, status.behind), (2, 1));
        let summary: Vec<(&str, Option<char>, Option<char>)> =
            status.changes.iter().map(|change| (change.path.as_str(), change.staged, change.unstaged)).collect();
        assert_eq!(
            summary,
            vec![
                ("src/App.vue", None, Some('M')),
                ("src/new file.ts", Some('A'), None),
                ("src/Main.vue", Some('R'), None),
                ("src/conflict.ts", None, Some('U')),
                ("notes.md", None, Some('?')),
            ]
        );
        assert_eq!(status.changes[2].from.as_deref(), Some("src/Old.vue"));
    }

    #[test]
    fn refuses_paths_that_look_like_options() {
        assert!(checked(&["--force".into()]).is_err());
        assert!(checked(&["/etc/passwd".into()]).is_err());
        assert!(checked(&[]).is_err());
        assert!(checked(&["src/App.vue".into()]).is_ok());
    }

    #[test]
    fn stages_and_commits_in_a_new_repository() {
        let root = std::env::temp_dir().join(format!("darkmatter-git-{}", std::process::id()));
        let _ = std::fs::remove_dir_all(&root);
        std::fs::create_dir_all(&root).unwrap();
        let path = root.to_string_lossy().into_owned();
        run(git(&root).args(["init", "--quiet", "-b", "main"])).unwrap();
        run(git(&root).args(["config", "user.name", "Test"])).unwrap();
        run(git(&root).args(["config", "user.email", "test@example.com"])).unwrap();
        std::fs::write(root.join("a.txt"), "a").unwrap();
        assert_eq!(git_status(path.clone()).changes[0].unstaged, Some('?'));
        git_stage(path.clone(), vec!["a.txt".into()]).unwrap();
        assert_eq!(git_status(path.clone()).changes[0].staged, Some('A'));
        git_unstage(path.clone(), vec!["a.txt".into()]).unwrap();
        assert_eq!(git_status(path.clone()).changes[0].unstaged, Some('?'));
        assert!(git_commit(path.clone(), "  ".into(), true).is_err());
        let hash = git_commit(path.clone(), "add a".into(), true).unwrap();
        assert_eq!(hash.len(), 7);
        assert_eq!(git_status(path).changes, Vec::new());
        let _ = std::fs::remove_dir_all(&root);
    }
}
