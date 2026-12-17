# Bash / ZshからsourceするWSL用のSSH Agent中継設定。
if grep -qi microsoft /proc/sys/kernel/osrelease 2>/dev/null &&
   command -v socat >/dev/null 2>&1 &&
   command -v npiperelay.exe >/dev/null 2>&1 &&
   command -v ss >/dev/null 2>&1; then
  export SSH_AUTH_SOCK="$HOME/.ssh/bitwarden-agent.sock"
  mkdir -p "$HOME/.ssh"
  if ! ss -xl | grep -Fq "$SSH_AUTH_SOCK"; then
    [ ! -S "$SSH_AUTH_SOCK" ] || rm "$SSH_AUTH_SOCK"
    if [ ! -e "$SSH_AUTH_SOCK" ] && [ ! -L "$SSH_AUTH_SOCK" ]; then
      socat "UNIX-LISTEN:$SSH_AUTH_SOCK,fork,mode=600" \
        "EXEC:npiperelay.exe -ei -s //./pipe/openssh-ssh-agent,nofork" \
        >/dev/null 2>&1 &
    fi
  fi
fi
