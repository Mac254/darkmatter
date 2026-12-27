#!/usr/bin/env bash
set -euo pipefail

version=0.16.2
root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
build="${XDG_CACHE_HOME:-$HOME/.cache}/darkmatter-window"
source="$build/neovide-$version"
target="$HOME/.local/bin/darkmatter-window"

export PATH="$PATH:$HOME/.cargo/bin"

for tool in git cargo; do
  if ! command -v "$tool" >/dev/null 2>&1; then
    echo "Building the window needs $tool. Get Rust from https://rustup.rs" >&2
    exit 1
  fi
done

if [ ! -d "$source" ]; then
  mkdir -p "$build"
  git clone --quiet --depth 1 --branch "$version" https://github.com/neovide/neovide.git "$source"
fi

git -C "$source" reset --quiet --hard
git -C "$source" clean --quiet -fd
git -C "$source" apply "$root/window/background-image.patch"

echo 'Building the Darkmatter window. This can take several minutes.'
cargo build --release --manifest-path "$source/Cargo.toml"

mkdir -p "$(dirname "$target")"
install -m 755 "$source/target/release/neovide" "$target"
echo "Installed $target"
