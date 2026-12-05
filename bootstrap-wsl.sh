#!/usr/bin/env bash
set -euo pipefail

if ! grep -qi microsoft /proc/sys/kernel/osrelease; then
  echo "このスクリプトは Ubuntu on WSL 用です。" >&2; exit 1
fi
if [[ "$(ps -p 1 -o comm=)" != systemd ]]; then
  echo "Nix のマルチユーザー導入には WSL の systemd を有効にしてください。" >&2; exit 1
fi
sudo apt update
sudo apt install -y build-essential ca-certificates curl git locales zsh
sudo locale-gen ja_JP.UTF-8
if ! command -v nix >/dev/null 2>&1; then
  sh <(curl --proto '=https' --tlsv1.2 -L https://nixos.org/nix/install) --daemon
fi
echo "ターミナルを開き直し、README.md の初回適用手順を実行してください。"
