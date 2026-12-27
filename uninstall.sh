#!/usr/bin/env bash
set -euo pipefail

config_home="${XDG_CONFIG_HOME:-$HOME/.config}"
data_home="${XDG_DATA_HOME:-$HOME/.local/share}"
state_home="${XDG_STATE_HOME:-$HOME/.local/state}"
cache_home="${XDG_CACHE_HOME:-$HOME/.cache}"
target="$config_home/darkmatter"

case "${1:-}" in
  '' | --purge) ;;
  *)
    echo 'Usage: ./uninstall.sh [--purge]' >&2
    exit 1
    ;;
esac

command_path="$HOME/.local/bin/darkmatter"
if [ "$(readlink "$command_path" || true)" = "$target/bin/darkmatter" ]; then
  rm -f "$command_path"
fi
rm -f "$HOME/.local/bin/darkmatter-window"
rm -rf "$data_home/fonts/darkmatter"
rm -f "$HOME/Library/Fonts/DarkmatterIcons.ttf"
rm -f "$data_home/applications/darkmatter.desktop" \
  "$data_home/icons/hicolor/scalable/apps/darkmatter.svg"

if [ -L "$target" ]; then
  rm -f "$target"
elif [ -d "$target" ]; then
  echo "Kept $target because it may hold your settings. Delete it yourself if you no longer need it."
fi

if [ "${1:-}" = --purge ]; then
  rm -rf "${data_home:?}/darkmatter" "${state_home:?}/darkmatter" "${cache_home:?}/darkmatter" \
    "${cache_home:?}/darkmatter-window"
  echo 'Removed plugins, language tools and saved choices.'
else
  echo "Kept plugins in $data_home/darkmatter. Use --purge to remove them too."
fi
