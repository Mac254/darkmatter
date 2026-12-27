#!/usr/bin/env bash
set -euo pipefail

repository="${LOVINCE_REPO:-https://github.com/Mac254/lovince-ide.git}"
config_home="${XDG_CONFIG_HOME:-$HOME/.config}"
data_home="${XDG_DATA_HOME:-$HOME/.local/share}"
bin_home="$HOME/.local/bin"
target="$config_home/lovince-ide"
minimum='0.11.2'
desktop=true
plugins=true

usage() {
  printf '%s\n' \
    'Usage: ./install.sh [options]' \
    '' \
    '  --no-desktop   skip the application menu entry' \
    '  --no-plugins   download plugins on first start instead' \
    '  --help         show this help'
}

say() { printf '==> %s\n' "$1"; }
fail() { printf 'Error: %s\n' "$1" >&2; exit 1; }

for argument in "$@"; do
  case "$argument" in
    --no-desktop) desktop=false ;;
    --no-plugins) plugins=false ;;
    --help) usage; exit 0 ;;
    *) usage >&2; fail "unknown option: $argument" ;;
  esac
done

missing=()
for tool in git curl tar nvim rg; do
  command -v "$tool" >/dev/null 2>&1 || missing+=("$tool")
done
if ! command -v cc >/dev/null 2>&1 && ! command -v gcc >/dev/null 2>&1 && ! command -v clang >/dev/null 2>&1; then
  missing+=('a C compiler')
fi
if [ "${#missing[@]}" -gt 0 ]; then
  printf 'Missing: %s\n' "${missing[@]}" >&2
  fail 'install these first, then run this again. See docs/install.md for the commands.'
fi

version="$(nvim --version | sed -n '1s/^NVIM v\([0-9.]*\).*/\1/p')"
if [ "$(printf '%s\n%s\n' "$minimum" "$version" | sort -V | head -n 1)" != "$minimum" ]; then
  fail "Neovim $minimum or newer is needed, found $version"
fi

command -v node >/dev/null 2>&1 || say 'Node.js was not found. Web language servers need it.'

script="${BASH_SOURCE[0]:-}"
checkout=''
if [ -n "$script" ] && [ -f "$script" ]; then
  directory="$(cd -- "$(dirname -- "$script")" && pwd -P)"
  if [ -f "$directory/lua/lovince/init.lua" ]; then
    checkout="$directory"
  fi
fi

mkdir -p "$config_home" "$bin_home"
command_path="$bin_home/lovince"
if [ -e "$command_path" ] && [ "$(readlink "$command_path" || true)" != "$target/bin/lovince" ]; then
  fail "$command_path already exists and belongs to something else. Move it, then run this again."
fi
if [ -e "$target" ] || [ -L "$target" ]; then
  if [ ! -f "$target/lua/lovince/init.lua" ]; then
    fail "$target exists and is not Lovince IDE. Move it, then run this again."
  fi
  say "Using the existing setup in $target"
elif [ -n "$checkout" ]; then
  ln -s "$checkout" "$target"
  say "Linked $target to $checkout"
else
  git clone "$repository" "$target"
fi

chmod +x "$target/bin/lovince"
ln -sfn "$target/bin/lovince" "$command_path"
say "Added the lovince command to $bin_home"

if [ "$desktop" = true ] && [ "$(uname -s)" = Linux ]; then
  applications="$data_home/applications"
  icons="$data_home/icons/hicolor/scalable/apps"
  mkdir -p "$applications" "$icons"
  cp "$target/assets/lovince.svg" "$icons/lovince-ide.svg"
  if command -v neovide >/dev/null 2>&1; then
    launch="$bin_home/lovince --gui %F"
    terminal=false
  else
    launch="$bin_home/lovince %F"
    terminal=true
  fi
  printf '%s\n' \
    '[Desktop Entry]' \
    'Type=Application' \
    'Name=Lovince IDE' \
    'GenericName=Code Editor' \
    'Comment=Edit, run and debug code' \
    "Exec=$launch" \
    'Icon=lovince-ide' \
    "Terminal=$terminal" \
    'Categories=Development;IDE;TextEditor;' \
    'MimeType=text/plain;inode/directory;' \
    'StartupWMClass=lovince-ide' >"$applications/lovince-ide.desktop"
  say 'Added Lovince IDE to the application menu'
fi

if [ "$plugins" = true ]; then
  say 'Downloading plugins and language tools. This can take a few minutes.'
  "$bin_home/lovince" --headless "+luafile $target/scripts/verify.lua"
fi

case ":$PATH:" in
  *":$bin_home:"*) ;;
  *) say "Add $bin_home to your PATH to use the lovince command" ;;
esac
say 'Done. Start it with: lovince'
