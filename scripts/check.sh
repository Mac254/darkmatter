#!/usr/bin/env bash
set -euo pipefail

cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.."
tools="${XDG_DATA_HOME:-$HOME/.local/share}/darkmatter/mason/bin"
export PATH="$PATH:$tools"

stylua --check .
shellcheck install.sh uninstall.sh bin/darkmatter scripts/check.sh scripts/build-window.sh scripts/release.sh
NVIM_APPNAME=darkmatter nvim --headless '+luafile tests/run.lua'
