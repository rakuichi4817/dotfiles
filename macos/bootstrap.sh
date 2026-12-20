#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"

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
eval "$(/opt/homebrew/bin/brew shellenv)"
brew bundle install --file="$SCRIPT_DIR/Brewfile" --no-upgrade

# Nix版がPATHにあっても、独立して更新できる公式版を導入する。
if [[ ! -x "$HOME/.opencode/bin/opencode" && ! -x "$HOME/.local/bin/opencode" ]]; then
  curl -fsSL https://opencode.ai/install | bash
fi

if [[ ! -e "$HOME/.oh-my-zsh" ]]; then
  git clone https://github.com/ohmyzsh/ohmyzsh.git "$HOME/.oh-my-zsh"
fi
if [[ -e "$HOME/.zshrc" || -L "$HOME/.zshrc" ]]; then
  echo "既存の ~/.zshrc を保持。必要に応じて $REPO_DIR/shell/.zshrc を使用してください。"
else
  cp "$REPO_DIR/shell/.zshrc" "$HOME/.zshrc"
fi

if ! gh extension list | grep -q 'github/gh-stack'; then
  gh extension install github/gh-stack || echo "gh-stackを導入できませんでした。gh auth login後に gh extension install github/gh-stack を実行してください。" >&2
fi

echo "README.md のnix-darwin適用手順を実行し、ターミナルを開き直してください。"
