{ lib, pkgs, username, ... }:
{
  # 対象ユーザー名は適用時に flake.nix から渡される。
  home.username = username;
  home.homeDirectory = if pkgs.stdenv.isDarwin then "/Users/${username}" else "/home/${username}";
  # Home Manager の互換性を保つための値。更新のたびに変更する必要はない。
  home.stateVersion = "24.11";

  # Mac と WSL の両方に入れるコマンド。
  home.packages = with pkgs; [
    git gh gh-stack jq curl wget unzip opencode
  ];

  # 既定ブラウザはユーザー単位のため、GUI ログイン後に設定する。
  launchd.agents.default-browser = lib.mkIf pkgs.stdenv.hostPlatform.isDarwin {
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

  # Bitwarden の SSH Agent は GUI ログイン後に利用できる。
  launchd.agents.bitwarden = lib.mkIf pkgs.stdenv.hostPlatform.isDarwin {
    enable = true;
    config = {
      ProgramArguments = [ "/usr/bin/open" "-g" "-a" "/Applications/Bitwarden.app" ];
      RunAtLoad = true;
    };
  };

  programs.home-manager.enable = true;
  # mise 本体は Nix で管理し、ランタイムのバージョンは mise に任せる。
  programs.mise = {
    enable = true;
    enableZshIntegration = true;
  };
  # ディレクトリごとの環境設定を Zsh で読み込めるようにする。
  programs.direnv = {
    enable = true;
    enableZshIntegration = true;
  };
  # Zsh の設定は Mac と WSL で共通。Home Manager が設定ファイルを生成する。
  programs.zsh = {
    enable = true;
    initContent = lib.optionalString pkgs.stdenv.hostPlatform.isDarwin ''
      # SSH 接続元から転送された Agent を優先し、それ以外は Bitwarden を使う。
      if [[ -S "$HOME/.bitwarden-ssh-agent.sock" ]] &&
         [[ -z "$SSH_CONNECTION" || -z "$SSH_AUTH_SOCK" || ! -S "$SSH_AUTH_SOCK" ]]; then
        export SSH_AUTH_SOCK="$HOME/.bitwarden-ssh-agent.sock"
      fi
    '';
    enableCompletion = true;
    autosuggestion.enable = true;
    syntaxHighlighting.enable = true;
    oh-my-zsh = {
      enable = true;
      plugins = [ "git" ];
      theme = "robbyrussell";
    };
  };
}
