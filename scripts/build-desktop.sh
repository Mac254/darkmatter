#!/usr/bin/env bash
set -euo pipefail

root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
target="$HOME/.local/bin/darkmatter-desktop"

export PATH="$PATH:$HOME/.cargo/bin:$HOME/.bun/bin"

for tool in cargo bun; do
  if ! command -v "$tool" >/dev/null 2>&1; then
    echo "Building the desktop window needs $tool." >&2
    exit 1
  fi
done

cd "$root/desktop"
bun install --frozen-lockfile
bun run tauri build --no-bundle
mkdir -p "$(dirname "$target")"
install -m 755 "$root/desktop/target/release/darkmatter-desktop" "$target"
echo "Installed $target"

if [ "$(uname -s)" = Linux ]; then
  data_home="${XDG_DATA_HOME:-$HOME/.local/share}"
  applications="$data_home/applications"
  icons="$data_home/icons/hicolor/scalable/apps"
  mkdir -p "$applications" "$icons"
  cp "$root/assets/darkmatter.svg" "$icons/darkmatter.svg"
  printf '%s\n' \
    '[Desktop Entry]' \
    'Type=Application' \
    'Name=Darkmatter Desktop' \
    'GenericName=Code Editor' \
    'Comment=Edit code in the Darkmatter window, with a Markdown preview' \
    "Exec=$HOME/.local/bin/darkmatter --desktop %F" \
    'Icon=darkmatter' \
    'Terminal=false' \
    'Categories=Development;IDE;TextEditor;' \
    'MimeType=text/plain;text/markdown;inode/directory;' \
    'Keywords=editor;code;neovim;markdown;' \
    'StartupWMClass=darkmatter-desktop' >"$applications/darkmatter-desktop.desktop"
  if command -v update-desktop-database >/dev/null 2>&1; then
    update-desktop-database "$applications" >/dev/null 2>&1 || true
  fi
  echo "Added Darkmatter Desktop to the application menu"
fi
