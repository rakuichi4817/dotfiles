#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"

step() { printf '\n==> %s\n' "$*"; }
warn() { printf '注意: %s\n' "$*" >&2; }

if ! grep -qi microsoft /proc/sys/kernel/osrelease; then
  echo "このスクリプトはUbuntu on WSL専用。" >&2
  exit 1
fi

# 基本ツールとZshプラグインはUbuntuのパッケージとして更新する。
step "aptの基本ツールとZshプラグインを導入"
sudo apt update
sudo apt install -y build-essential ca-certificates curl direnv git jq locales \
  unzip wget zsh zsh-autosuggestions zsh-syntax-highlighting
sudo locale-gen ja_JP.UTF-8

# 既存のghは変更しない。未導入ならUbuntuのパッケージを使用。
step "GitHub CLIを確認"
if command -v gh >/dev/null 2>&1; then
  echo "既存のghを使用: $(command -v gh)"
else
  sudo apt install -y gh
fi

# 個別に更新するツールはユーザー領域に公式インストーラーで導入。
export PATH="$HOME/.local/bin:$HOME/.opencode/bin:$PATH"
step "miseを確認"
if command -v mise >/dev/null 2>&1; then
  echo "既存のmiseを使用: $(command -v mise)"
else
  curl -fsSL https://mise.run | sh
fi
step "OpenCodeを確認"
if command -v opencode >/dev/null 2>&1; then
  echo "既存のOpenCodeを使用: $(command -v opencode)"
else
  curl -fsSL https://opencode.ai/install | bash
fi

# Oh My Zshの既存データとユーザーの.zshrcは上書きしない。
step "Oh My ZshとZsh設定を確認"
if [[ -e "$HOME/.oh-my-zsh" ]]; then
  echo "既存の ~/.oh-my-zsh を保持"
else
  git clone https://github.com/ohmyzsh/ohmyzsh.git "$HOME/.oh-my-zsh"
fi
if [[ -e "$HOME/.zshrc" || -L "$HOME/.zshrc" ]]; then
  echo "既存の ~/.zshrc を保持。必要に応じて $REPO_DIR/config/.zshrc を参照"
else
  ln -s "$REPO_DIR/config/.zshrc" "$HOME/.zshrc"
  echo "~/.zshrc にWSL用設定へのリンクを作成"
fi

# gh-stackはCLI拡張として管理。認証などで失敗した場合は手動導入を案内。
step "gh-stack拡張を確認"
if command -v gh-stack >/dev/null 2>&1 || gh extension list | grep -q 'github/gh-stack'; then
  echo "既存のgh-stackを使用"
elif gh extension install github/gh-stack; then
  echo "gh-stackを導入"
else
  warn "gh-stackを導入できなかった。gh auth login後に gh extension install github/gh-stack を実行"
fi

# Docker DesktopのWSL Integrationを利用し、Docker Engineは導入しない。
step "Dockerの導入と接続を確認"
if ! command -v docker >/dev/null 2>&1; then
  warn "Docker CLIが見つからない。WindowsでDocker DesktopとWSL Integrationを有効化"
elif timeout 15s docker version; then
  echo "Docker CLIとデーモンへの接続を確認"
else
  warn "Dockerデーモンに接続できない。Docker Desktopの起動とWSL Integrationを確認"
fi

step "セットアップ完了"
echo "必要に応じて chsh -s /usr/bin/zsh を実行し、再ログイン"
