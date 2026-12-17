{ pkgs, username, ... }:
{
  # 対象ユーザー名は適用時に flake.nix から渡される。
  home.username = username;
  home.homeDirectory = "/Users/${username}";
  # Home Manager の互換性を保つための値。更新のたびに変更する必要はない。
  home.stateVersion = "24.11";

  # Macのユーザー環境で使うコマンド。
  home.packages = with pkgs; [
    git gh gh-stack jq curl wget unzip opencode
  ];

  # 既定ブラウザはユーザー単位のため、GUI ログイン後に設定する。
  launchd.agents.default-browser = {
    enable = true;
    config = {
      ProgramArguments = [
        "${pkgs.writeShellScript "set-default-browser" ''
          if [ -d "/Applications/Google Chrome.app" ]; then
            ${pkgs.duti}/bin/duti -s com.google.Chrome http
            ${pkgs.duti}/bin/duti -s com.google.Chrome https
          fi
        ''}"
      ];
      RunAtLoad = true;
    };
  };

  # 入力ソースはユーザーの GUI セッションで登録し、ログイン時に日本語を選択する。
  launchd.agents.google-japanese-input = {
    enable = true;
    config = {
      ProgramArguments = [ "/usr/bin/swift" "${./macos/google-japanese-input.swift}" ];
      RunAtLoad = true;
      StandardErrorPath = "/tmp/google-japanese-input.log";
    };
  };

  # Bitwarden の SSH Agent は GUI ログイン後に利用できる。
  launchd.agents.bitwarden = {
    enable = true;
    config = {
      ProgramArguments = [ "/usr/bin/open" "-g" "-a" "/Applications/Bitwarden.app" ];
      RunAtLoad = true;
    };
  };

  programs.home-manager.enable = true;
  programs.mise = {
    enable = true;
    enableZshIntegration = true;
  };
  programs.direnv = {
    enable = true;
    enableZshIntegration = true;
  };
  # Zshとプラグインの設定はHome Managerで管理する。
  programs.zsh = {
    enable = true;
    initContent = ''
      # 日本語ロケールと旧設定の一覧表示を引き継ぐ。
      export LANG="ja_JP.UTF-8"
      export LC_CTYPE="ja_JP.UTF-8"
      alias ll='ls -lah'

      # 旧設定の履歴オプションを引き継ぐ。
      setopt APPEND_HISTORY INC_APPEND_HISTORY SHARE_HISTORY EXTENDED_HISTORY
      setopt HIST_IGNORE_ALL_DUPS HIST_REDUCE_BLANKS

      # 転送されたSSH Agentを優先し、なければローカルのBitwardenを使う。
      if [[ -S "$HOME/.bitwarden-ssh-agent.sock" ]] &&
         [[ -z "$SSH_CONNECTION" || -z "$SSH_AUTH_SOCK" || ! -S "$SSH_AUTH_SOCK" ]]; then
        export SSH_AUTH_SOCK="$HOME/.bitwarden-ssh-agent.sock"
      fi
    '';
    enableCompletion = true;
    history.size = 100000;
    history.save = 100000;
    autosuggestion.enable = true;
    syntaxHighlighting.enable = true;
    oh-my-zsh = {
      enable = true;
      plugins = [ "git" ];
      theme = "gozilla";
    };
  };
}
