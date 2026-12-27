#!/usr/bin/env bash
set -euo pipefail

cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.."
tools="${XDG_DATA_HOME:-$HOME/.local/share}/lovince-ide/mason/bin"
export PATH="$PATH:$tools"

stylua --check .
shellcheck install.sh uninstall.sh bin/lovince scripts/check.sh
NVIM_APPNAME=lovince-ide nvim --headless '+luafile tests/run.lua'
