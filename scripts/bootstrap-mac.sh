#!/usr/bin/env bash
set -euo pipefail

[[ "$(uname -s)" == Darwin && "$(uname -m)" == arm64 ]] || {
  echo "Apple Silicon macOS が必要です。" >&2; exit 1;
}
xcode-select -p >/dev/null 2>&1 || {
  echo "先に xcode-select --install を実行してください。" >&2; exit 1;
}
if ! command -v nix >/dev/null 2>&1; then
  sh <(curl --proto '=https' --tlsv1.2 -L https://nixos.org/nix/install) --daemon
fi
if ! command -v brew >/dev/null 2>&1 && [[ ! -x /opt/homebrew/bin/brew ]]; then
  /bin/bash -c "$(curl --proto '=https' --tlsv1.2 -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"
fi
echo "ターミナルを開き直し、README.md の初回適用手順を実行してください。"
