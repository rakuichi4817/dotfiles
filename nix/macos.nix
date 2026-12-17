{ username, ... }:
{
  # 監視の設定は見通しのため別ファイルに分ける。
  imports = [ ./macos/monitoring.nix ];

  # Mac mini M4 は Apple Silicon（ARM64）。
  nixpkgs.hostPlatform = "aarch64-darwin";
  users.users.${username}.home = "/Users/${username}";
  system.primaryUser = username;
  # nix-darwin の互換性を保つ値。更新のたびに変更しない。
  system.stateVersion = 5;

  # Flake と nix コマンドの新しい操作方法を有効化する。
  nix.settings.experimental-features = [ "nix-command" "flakes" ];
  # 適用前に公開鍵を登録すること。パスワードと root での SSH ログインは無効。
  services.openssh = {
    enable = true;
    extraConfig = ''
      PasswordAuthentication no
      KbdInteractiveAuthentication no
      PermitRootLogin no
    '';
  };
  # サーバーとして利用するため本体のスリープを避ける。
  power = {
    sleep.computer = "never";
    sleep.display = 10;
    restartAfterPowerFailure = true;
  };
  # Finder と Dock の見た目。
  system.defaults = {
    NSGlobalDomain.AppleShowAllExtensions = true;
    dock.autohide = true;
  };
  # GUI アプリは Homebrew で管理。既存アプリの自動削除・自動更新はしない。
  homebrew = {
    enable = true;
    casks = [ "bitwarden" "chatgpt" "docker-desktop" "google-chrome" "google-japanese-ime" "tailscale-app" "visual-studio-code" ];
    onActivation.cleanup = "none";
    onActivation.autoUpdate = false;
    onActivation.upgrade = false;
  };
}
