#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
echo "WSL の初期準備を実行します。Nix の適用手順は README.md を参照してください。"
exec bash "$SCRIPT_DIR/bootstrap-wsl.sh"
