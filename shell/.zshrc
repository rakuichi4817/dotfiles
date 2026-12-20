# MacとWSLで共通のZsh設定。
typeset -U path PATH
if [[ "$OSTYPE" == darwin* && -x /opt/homebrew/bin/brew ]]; then
  eval "$(/opt/homebrew/bin/brew shellenv)"
fi
export PATH="$HOME/.local/bin:$HOME/.opencode/bin:$PATH"
export ZSH="$HOME/.oh-my-zsh"
ZSH_THEME="gozilla"
plugins=(git)

export LANG="ja_JP.UTF-8"
export LC_CTYPE="ja_JP.UTF-8"

if [[ -r "$ZSH/oh-my-zsh.sh" ]]; then
  source "$ZSH/oh-my-zsh.sh"
fi

alias ll='ls -lah'

# 旧設定と同じ履歴件数・オプションを使用。
HISTFILE="$HOME/.zsh_history"
HISTSIZE=100000
SAVEHIST=100000
setopt APPEND_HISTORY INC_APPEND_HISTORY SHARE_HISTORY EXTENDED_HISTORY
setopt HIST_IGNORE_ALL_DUPS HIST_REDUCE_BLANKS

if command -v mise >/dev/null 2>&1; then
  eval "$(mise activate zsh)"
fi
if command -v direnv >/dev/null 2>&1; then
  eval "$(direnv hook zsh)"
fi

# 転送されたAgentを優先し、MacではローカルのBitwardenを使う。
if [[ "$OSTYPE" == darwin* && -S "$HOME/.bitwarden-ssh-agent.sock" ]] &&
   [[ -z "$SSH_CONNECTION" || -z "$SSH_AUTH_SOCK" || ! -S "$SSH_AUTH_SOCK" ]]; then
  export SSH_AUTH_SOCK="$HOME/.bitwarden-ssh-agent.sock"
elif [[ "$OSTYPE" != darwin* && -f "$HOME/.config/dotfiles/bitwarden-agent-enabled" && -r "$HOME/.config/dotfiles/bitwarden-agent.sh" ]]; then
  source "$HOME/.config/dotfiles/bitwarden-agent.sh"
fi

# 構文ハイライトは最後に読み込む。
if [[ "$OSTYPE" == darwin* ]]; then
  [[ ! -r /opt/homebrew/share/zsh-autosuggestions/zsh-autosuggestions.zsh ]] || source /opt/homebrew/share/zsh-autosuggestions/zsh-autosuggestions.zsh
  [[ ! -r /opt/homebrew/share/zsh-syntax-highlighting/zsh-syntax-highlighting.zsh ]] || source /opt/homebrew/share/zsh-syntax-highlighting/zsh-syntax-highlighting.zsh
else
  if [[ -r /usr/share/zsh-autosuggestions/zsh-autosuggestions.zsh ]]; then
    source /usr/share/zsh-autosuggestions/zsh-autosuggestions.zsh
  fi
  if [[ -r /usr/share/zsh-syntax-highlighting/zsh-syntax-highlighting.zsh ]]; then
    source /usr/share/zsh-syntax-highlighting/zsh-syntax-highlighting.zsh
  fi
fi
