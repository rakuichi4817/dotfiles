{ pkgs, username, ... }:
{
  # 対象ユーザー名は適用時に flake.nix から渡される。
  home.username = username;
  home.homeDirectory = "/Users/${username}";
  # Home Manager の互換性を保つための値。更新のたびに変更する必要はない。
  home.stateVersion = "24.11";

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
      ProgramArguments = [ "/usr/bin/swift" "${./google-japanese-input.swift}" ];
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

  # GUI ログイン時に Docker Desktop をバックグラウンドで起動する。
  launchd.agents.docker-desktop = {
    enable = true;
    config = {
      ProgramArguments = [ "/usr/bin/open" "-g" "-a" "/Applications/Docker.app" ];
      RunAtLoad = true;
    };
  };

  programs.home-manager.enable = true;
}
