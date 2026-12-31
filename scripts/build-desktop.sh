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
