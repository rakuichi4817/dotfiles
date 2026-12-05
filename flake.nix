{
  description = "Mac mini and WSL development environments";

  # 設定に必要な外部プロジェクト。具体的なバージョンは flake.lock に記録される。
  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixpkgs-unstable";
    nix-darwin.url = "github:LnL7/nix-darwin";
    # それぞれが別々の nixpkgs を使わないよう、共通のものにそろえる。
    nix-darwin.inputs.nixpkgs.follows = "nixpkgs";
    home-manager.url = "github:nix-community/home-manager";
    home-manager.inputs.nixpkgs.follows = "nixpkgs";
  };

  outputs = { nixpkgs, nix-darwin, home-manager, ... }:
    let
      # sudo の実行ユーザーと混同しないよう、適用時に対象ユーザー名を渡す。
      username =
        let value = builtins.getEnv "SETUP_USER";
        in if value == "" then throw "Set SETUP_USER and use --impure (see README.md)" else value;
      # WSL は通常 x86_64。ARM64 の場合だけ環境変数で変更する。
      linuxSystem =
        let value = builtins.getEnv "SETUP_SYSTEM";
        in if value == "" then "x86_64-linux" else value;
    in {
      # Mac の OS 設定に Home Manager のユーザー設定を組み込む。
      darwinConfigurations.mac-mini = nix-darwin.lib.darwinSystem {
        specialArgs = { inherit username; };
        modules = [
          ./macos.nix
          home-manager.darwinModules.home-manager
          {
            home-manager.useGlobalPkgs = true;
            home-manager.useUserPackages = true;
            home-manager.extraSpecialArgs = { inherit username; };
            home-manager.users.${username} = import ./common.nix;
          }
        ];
      };

      # WSL は Ubuntu のまま、ユーザー環境だけ Home Manager で管理する。
      homeConfigurations.wsl = home-manager.lib.homeManagerConfiguration {
        pkgs = import nixpkgs { system = linuxSystem; };
        extraSpecialArgs = { inherit username; };
        modules = [ ./common.nix ./wsl.nix ];
      };
    };
}
