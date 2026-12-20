# dotfiles

Mac miniとUbuntu on WSL向けの個人設定。MacはOS・監視をNix、アプリとコマンドをHomebrewなどで管理する。WSLはaptと公式インストーラーを使う。

## 構成

- `flake.nix` / `flake.lock`：Nixの入口と依存バージョン
- `macos/`：Macのセットアップ、`Brewfile`、Nix設定
- `wsl/`：WSLのセットアップとBitwarden SSH Agent中継
- `shell/.zshrc`：Mac・WSL共通のZsh設定
- `docs/remote-access.md`：Tailscale、SSH、Bitwarden、監視の詳細

## Mac mini

Apple SiliconのmacOSでCommand Line Toolsを導入し、リポジトリを取得する。

```bash
xcode-select --install
git clone https://github.com/rakuichi4817/dotfiles.git ~/dotfiles
cd ~/dotfiles
bash ./macos/bootstrap.sh
```

スクリプトはNix、Homebrewのアプリ・コマンド、OpenCode、Oh My Zsh、gh-stackを導入する。既存の `~/.zshrc` は上書きしない。既存アプリとHomebrewの競合にも注意する。

**Nixの適用前に接続元の公開鍵を `~/.ssh/authorized_keys` に登録し、Macを直接操作できる状態にする。** SSHのパスワード認証とrootログインが無効になる。

```bash
cd ~/dotfiles
export SETUP_USER="$(id -un)"
nix --extra-experimental-features 'nix-command flakes' build \
  --impure "path:$PWD#darwinConfigurations.mac-mini.system"
sudo ./result/activate
```

旧Nix設定から移行する場合、Home Manager管理の `~/.zshrc` が適用時に削除されることがある。適用後に確認し、存在しなければ `cp shell/.zshrc ~/.zshrc` を実行する。残っている場合は内容を確認してから必要に応じて置き換える。新しいターミナルで `command -v git mise opencode` を確認する。

初回はBitwardenでSSH Agentを有効化し、Tailscaleにログインする。Docker DesktopはHome ManagerのLaunchAgentがGUIログイン時に自動起動する。初回はDocker Desktopの画面でセットアップを完了する。必要に応じて `gh auth login` を実行する。ChromeのデフォルトブラウザとGoogle日本語入力の設定はGUIログイン時に試みるため、手動変更が次のログイン時に戻る場合がある。日本語入力の自動選択に失敗した場合は `/tmp/google-japanese-input.log` を確認し、システム設定で追加する。Prometheusは `http://127.0.0.1:9090` で確認できる。

Grafanaは `http://127.0.0.1:3000` でログインせず閲覧できる。リモート接続と公開範囲は[監視と復旧](docs/remote-access.md#監視と復旧)を参照。

## Ubuntu on WSL

Windows側でDocker DesktopのWSL Integrationを有効化し、WSLで実行する。

```bash
git clone https://github.com/rakuichi4817/dotfiles.git ~/dotfiles
cd ~/dotfiles
bash ./wsl/bootstrap.sh
```

既存の `~/.zshrc` は上書きしない。必要に応じて `chsh -s /usr/bin/zsh` を実行し、再ログインする。WindowsのBitwarden SSH Agentを使う場合は [リモートアクセスの手順](docs/remote-access.md) を参照。

Orcaを使う場合は[Windows版](https://orca.dev/download)を導入し、Settings → Remote Orca servers → WSL hostsからWSL 2ディストリビューションを追加する。初回接続時にOrcaがWSL内にサーバーを導入する。詳細は[公式のWSL Hosts手順](https://orca.dev/docs/wsl-hosts)を参照。

## 更新

MacのNix設定：

```bash
cd ~/dotfiles
nix flake update
git diff flake.lock
SETUP_USER="$(id -un)" nix build --impure "path:$PWD#darwinConfigurations.mac-mini.system" && sudo ./result/activate
```

MacのHomebrewは `brew update && brew upgrade`、OpenCodeは `opencode update`、Oh My Zshは `omz update`、gh-stackは `gh extension upgrade stack` で更新する。`Brewfile` の変更は `brew bundle install --file=./macos/Brewfile --no-upgrade` で反映する。

WSLは `sudo apt update && sudo apt upgrade`、`mise self-update`、`mise upgrade`、`opencode update`、`omz update`、`gh extension upgrade stack` などで更新する。Node.jsなどのランタイムは両環境ともmiseで管理する。

秘密鍵や認証情報はリポジトリに保存しない。
