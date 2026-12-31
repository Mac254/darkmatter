use crate::{CommandResult, Error, Session};
use nvim_host::Host;
use serde::Deserialize;
use tauri::webview::WebviewBuilder;
use tauri::{AppHandle, LogicalPosition, LogicalSize, Manager, Rect, Url, WebviewUrl};
use tauri_plugin_opener::OpenerExt;

const LABEL: &str = "app";
const PICK_SCHEME: &str = "darkmatter-pick";
const INSPECT: &str = include_str!("inspect.js");

#[derive(Debug, Clone, Copy, Deserialize)]
pub struct Bounds {
    x: f64,
    y: f64,
    width: f64,
    height: f64,
}

impl Bounds {
    fn rect(self) -> Rect {
        Rect {
            position: LogicalPosition::new(self.x.max(0.0), self.y.max(0.0)).into(),
            size: LogicalSize::new(self.width.max(1.0), self.height.max(1.0)).into(),
        }
    }
}

#[derive(Debug, Clone, PartialEq, Eq)]
pub struct Pick {
    pub file: String,
    pub line: u32,
    pub column: u32,
}

pub fn is_local(url: &Url) -> bool {
    if !matches!(url.scheme(), "http" | "https") {
        return false;
    }
    match url.host() {
        Some(url::Host::Domain(name)) => name == "localhost" || name.ends_with(".localhost"),
        Some(url::Host::Ipv4(address)) => address.is_loopback(),
        Some(url::Host::Ipv6(address)) => address.is_loopback(),
        None => false,
    }
}

pub fn read_pick(url: &Url) -> Option<Pick> {
    if url.scheme() != PICK_SCHEME {
        return None;
    }
    let mut pick = Pick { file: String::new(), line: 1, column: 1 };
    for (key, value) in url.query_pairs() {
        match key.as_ref() {
            "file" => pick.file = value.into_owned(),
            "line" => pick.line = value.parse().unwrap_or(1).max(1),
            "column" => pick.column = value.parse().unwrap_or(1).max(1),
            _ => {}
        }
    }
    (!pick.file.is_empty()).then_some(pick)
}

fn send_pick(host: &Host, pick: Pick) -> nvim_host::Result<()> {
    host.exec_lua(
        "require('darkmatter.app_preview').pick(...)",
        vec![pick.file.into(), pick.line.into(), pick.column.into()],
    )
}

fn navigation(app: AppHandle) -> impl Fn(&Url) -> bool + Send + 'static {
    move |url| {
        if let Some(pick) = read_pick(url) {
            let _ = app.state::<Session>().with_host(|host| send_pick(host, pick));
            return false;
        }
        if is_local(url) || url.scheme() == "about" || url.scheme() == "blob" || url.scheme() == "data" {
            return true;
        }
        if matches!(url.scheme(), "http" | "https" | "mailto") {
            let _ = app.opener().open_url(url.as_str(), None::<&str>);
        }
        false
    }
}

fn parse(url: &str) -> CommandResult<Url> {
    let url = Url::parse(url).map_err(|_| Error::Address(url.to_owned()))?;
    if is_local(&url) {
        Ok(url)
    } else {
        Err(Error::Address(url.to_string()))
    }
}

#[tauri::command]
pub fn app_open(app: AppHandle, url: String, bounds: Bounds) -> CommandResult {
    let url = parse(&url)?;
    if let Some(webview) = app.get_webview(LABEL) {
        webview.navigate(url)?;
        webview.set_bounds(bounds.rect())?;
        webview.show()?;
        return Ok(());
    }
    let window = app.get_window("main").ok_or(Error::NoWindow)?;
    let builder = WebviewBuilder::new(LABEL, WebviewUrl::External(url))
        .initialization_script(INSPECT)
        .on_navigation(navigation(app.clone()));
    let rect = bounds.rect();
    window.add_child(builder, rect.position, rect.size)?;
    Ok(())
}

#[tauri::command]
pub fn app_bounds(app: AppHandle, bounds: Bounds) -> CommandResult {
    if let Some(webview) = app.get_webview(LABEL) {
        webview.set_bounds(bounds.rect())?;
    }
    Ok(())
}

#[tauri::command]
pub fn app_reload(app: AppHandle) -> CommandResult {
    if let Some(webview) = app.get_webview(LABEL) {
        webview.reload()?;
    }
    Ok(())
}

#[tauri::command]
pub fn app_close(app: AppHandle) -> CommandResult {
    if let Some(webview) = app.get_webview(LABEL) {
        webview.close()?;
    }
    Ok(())
}

#[cfg(test)]
mod tests {
    use super::*;

    fn url(text: &str) -> Url {
        Url::parse(text).expect("a valid url")
    }

    #[test]
    fn only_local_addresses_are_shown() {
        for address in
            ["http://localhost:5173/", "http://127.0.0.1:3000", "http://[::1]:8080/", "https://app.localhost/"]
        {
            assert!(is_local(&url(address)), "{address}");
        }
        for address in
            ["https://example.com", "http://localhost.evil.com", "file:///etc/passwd", "http://10.0.0.2:3000"]
        {
            assert!(!is_local(&url(address)), "{address}");
        }
    }

    #[test]
    fn picks_carry_a_file_and_position() {
        let pick = read_pick(&url("darkmatter-pick://open?file=src%2FApp.vue&line=12&column=3"));
        assert_eq!(pick, Some(Pick { file: "src/App.vue".into(), line: 12, column: 3 }));
        let fallback = read_pick(&url("darkmatter-pick://open?file=a.tsx&line=zero"));
        assert_eq!(fallback, Some(Pick { file: "a.tsx".into(), line: 1, column: 1 }));
        assert_eq!(read_pick(&url("darkmatter-pick://open?line=3")), None);
        assert_eq!(read_pick(&url("http://localhost/?file=a")), None);
    }
}
