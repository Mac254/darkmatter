#!/usr/bin/env bash
set -euo pipefail

config_home="${XDG_CONFIG_HOME:-$HOME/.config}"
data_home="${XDG_DATA_HOME:-$HOME/.local/share}"
state_home="${XDG_STATE_HOME:-$HOME/.local/state}"
cache_home="${XDG_CACHE_HOME:-$HOME/.cache}"
target="$config_home/lovince-ide"

case "${1:-}" in
  '' | --purge) ;;
  *)
    echo 'Usage: ./uninstall.sh [--purge]' >&2
    exit 1
    ;;
esac

command_path="$HOME/.local/bin/lovince"
if [ "$(readlink "$command_path" || true)" = "$target/bin/lovince" ]; then
  rm -f "$command_path"
fi
rm -f "$data_home/applications/lovince-ide.desktop" \
  "$data_home/icons/hicolor/scalable/apps/lovince-ide.svg"

if [ -L "$target" ]; then
  rm -f "$target"
elif [ -d "$target" ]; then
  echo "Kept $target because it may hold your settings. Delete it yourself if you no longer need it."
fi

if [ "${1:-}" = --purge ]; then
  rm -rf "${data_home:?}/lovince-ide" "${state_home:?}/lovince-ide" "${cache_home:?}/lovince-ide"
  echo 'Removed plugins, language tools and saved choices.'
else
  echo "Kept plugins in $data_home/lovince-ide. Use --purge to remove them too."
fi
