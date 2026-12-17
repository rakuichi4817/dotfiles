# dotfiles

Mac miniはNix、Ubuntu on WSLはaptと各ツールの公式インストーラーで管理する個人用設定。Zshは両環境で同等の機能を設定。

| 環境 | 管理するもの |
|---|---|
| WSL | apt、mise、OpenCode、Oh My Zshなど。ツールごとに更新 |
| Mac | Nix/Home Manager、Bitwarden、Tailscale、VS Code、Docker Desktop、Google Chrome、Google 日本語入力、Prometheus |

Macのmise本体はNix、WSLでは公式インストーラーで管理。Node.jsなどのランタイムはmiseで管理。

## 構成

| パス | 内容 |
|---|---|
| `flake.nix` / `flake.lock` | Nix flake の入口と依存バージョン |
| `nix/macos-home.nix` | MacのHome Manager設定 |
| `nix/macos.nix` | macOS と Homebrew アプリ |
| `nix/macos/monitoring.nix` | Prometheus と OpenTelemetry Collector |
| `config/.zshrc` | WSLのZsh設定 |
| `scripts/` | 各環境の初期導入スクリプト |
| `docs/remote-access.md` | Tailscale・SSH・Bitwardenの手順 |

## セットアップ：Ubuntu on WSL

### 1. 準備

Ubuntu on WSLを用意。Windows側でDocker DesktopのWSL Integrationを有効化。WSL内にDocker Engineは不要。

### 2. リポジトリ取得と初期準備

```bash
git clone https://github.com/rakuichi4817/dotfiles.git ~/dotfiles
cd ~/dotfiles
bash ./scripts/bootstrap-wsl.sh
```

初期準備後、ターミナルを開き直してリポジトリに戻る。

### 3. セットアップ完了

スクリプトは基本ツール、GitHub CLI、mise、OpenCode、Oh My ZshとZshプラグインを導入し、Dockerへの接続を確認。既存の `~/.zshrc` は上書きしない。必要に応じて `chsh -s /usr/bin/zsh` を実行し、再ログイン。

## セットアップ：Mac mini

### 1. 準備

macOSの初期設定後、Command Line Toolsを導入。

```bash
xcode-select --install
```

この設定ではSSHのパスワード認証とrootログインを無効化。**先に接続元の公開鍵を `~/.ssh/authorized_keys` に登録**。初回適用はMacを直接操作できる状態で実施。

### 2. リポジトリ取得と初期準備

```bash
git clone https://github.com/rakuichi4817/dotfiles.git ~/dotfiles
cd ~/dotfiles
bash ./scripts/bootstrap-mac.sh
```

初期準備後、ターミナルを開き直す。既存の `~/.zshrc` や手動導入済みのBitwarden・Docker Desktop・Google Chromeなどは、適用前に競合を確認。

### 3. nix-darwinを適用

```bash
cd ~/dotfiles
export SETUP_USER="$(id -un)"
nix --extra-experimental-features 'nix-command flakes' build \
  --impure "path:$PWD#darwinConfigurations.mac-mini.system"
sudo ./result/activate
```

### 4. 初回設定

- BitwardenにログインしてSSH Agentを有効化。必要なSSH鍵を作成または取り込み、GitHubには公開鍵を登録。
- パスキーをBitwardenで使う場合、Bitwardenの「設定 → アプリ設定 → パスキープロバイダー → システム設定で管理」からmacOSの「一般 → 自動入力とパスワード」でBitwardenを有効化。
- Tailscaleにログイン。macOSがネットワーク拡張の許可を求めたら承認。
- Docker Desktopを起動し、初回設定。
- Google 日本語入力は GUI ログイン時に入力ソースへの追加・選択を試みる。環境によっては自動選択に失敗するため、失敗時は `/tmp/google-japanese-input.log` を確認し、「システム設定 → キーボード → テキスト入力 → 入力ソース」から手動で追加・選択する。標準の日本語入力は削除しない。
- `gh auth login` でGitHubにログイン。
- `ssh-add -l` と `ssh -T git@github.com` でSSH AgentとGitHub接続を確認。
- Prometheusは `http://127.0.0.1:9090` で確認。

Google Chromeをデフォルトブラウザにする確認が表示されたら承認。自動で切り替わらない場合は「システム設定 → デスクトップとDock」から選択。

## 更新

MacのNix管理ツールは、依存を更新してからビルド・適用。

```bash
cd ~/dotfiles
nix flake update
git diff flake.lock
SETUP_USER="$(id -un)" nix build --impure "path:$PWD#darwinConfigurations.mac-mini.system" && sudo ./result/activate
```

`flake.lock` の変更は、他の環境と共有する場合にコミット。Homebrewアプリは別途更新。

WSLは `sudo apt update && sudo apt upgrade`、`mise self-update`、`mise upgrade`、`opencode update`、`omz update` など各ツールの方法で更新。`gh-stack` 拡張は `gh extension upgrade stack` で更新。

Gitのコミット名義が未設定なら、GitHub Settings → Emailsで確認した `noreply` アドレスを設定。

```bash
git config --global user.name "rakuichi4817"
git config --global user.email "40784075+rakuichi4817@users.noreply.github.com"
```

Tailscale経由のSSH接続、Bitwarden Agent転送、監視の詳細は `docs/` を参照。秘密鍵や認証情報はリポジトリに保存しない。
