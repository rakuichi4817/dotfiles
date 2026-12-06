#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"

bitwarden=""
for arg in "$@"; do
  case "$arg" in
    --bitwarden) bitwarden=enabled ;;
    --no-bitwarden) bitwarden=disabled ;;
    -h|--help)
      echo "使い方: bash ./scripts/bootstrap-wsl.sh [--bitwarden|--no-bitwarden]"
      exit 0
      ;;
    *)
      echo "不明なオプション: $arg" >&2
      exit 1
      ;;
  esac
done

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
  socat unzip wget zsh zsh-autosuggestions zsh-syntax-highlighting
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
  cp "$REPO_DIR/config/.zshrc" "$HOME/.zshrc"
  echo "WSL用設定を ~/.zshrc にコピー"
fi

step "Bitwarden SSH Agentの中継を確認"
mkdir -p "$HOME/.config/dotfiles"
cp "$REPO_DIR/config/bitwarden-agent.sh" "$HOME/.config/dotfiles/bitwarden-agent.sh"
if [[ "$bitwarden" == enabled ]]; then
  touch "$HOME/.config/dotfiles/bitwarden-agent-enabled"
  echo "Bitwarden SSH Agentを有効化"
elif [[ "$bitwarden" == disabled ]]; then
  rm -f "$HOME/.config/dotfiles/bitwarden-agent-enabled"
  echo "Bitwarden SSH Agentを無効化"
fi
if [[ -f "$HOME/.config/dotfiles/bitwarden-agent-enabled" ]] && ! command -v npiperelay.exe >/dev/null 2>&1; then
  warn "npiperelay.exeが見つからない。Windowsで winget install --id albertony.npiperelay --exact を実行し、WSLターミナルを開き直す"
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
