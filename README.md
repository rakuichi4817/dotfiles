# dotfiles

Mac mini（Apple Silicon）と Ubuntu on WSL の開発環境設定。

## Mac mini

### 1. Command Line Toolsのインストール

```bash
xcode-select --install
```

### 2. セットアップ

```bash
git clone https://github.com/rakuichi4817/dotfiles.git ~/dotfiles
cd ~/dotfiles
bash macos/bootstrap.sh
```

完了後、ターミナルを開き直す。

### 3. 初期設定

- Bitwardenにログインし、SSH Agentを有効化
- Tailscaleにログインし、[Machines](https://console.tailscale.com/admin/machines)で新しい端末を承認
- 登録した端末のTailscale IPv4を確認し、必要に応じて[アクセス制御（Grants）](docs/remote-access.md#tailscale)を更新
- 接続元のSSH公開鍵を `~/.ssh/authorized_keys` に登録

詳細は[リモートアクセス](docs/remote-access.md)を参照。

### 4. Nix設定の適用

> [!WARNING]
> SSHのパスワード認証とrootログインが無効になるため、事前に公開鍵を登録すること。

```bash
cd ~/dotfiles
export SETUP_USER="$(id -un)"
nix --extra-experimental-features 'nix-command flakes' build \
  --impure "path:$PWD#darwinConfigurations.mac-mini.system"
sudo ./result/activate
```

### 5. 再ログイン

- Docker Desktopの初期設定
- GitHub CLIの認証（`gh auth login`）

### 6. 動作確認

```bash
docker version
docker compose version
tailscale status
```

## Ubuntu on WSL

### 1. Windows側の準備

- Docker Desktopのインストール
- WSL Integrationの有効化

### 2. セットアップ

```bash
git clone https://github.com/rakuichi4817/dotfiles.git ~/dotfiles
cd ~/dotfiles
bash wsl/bootstrap.sh
```

### 3. Zshの設定

```bash
chsh -s /usr/bin/zsh
```

再ログインする。

### 4. 動作確認

```bash
docker version
mise --version
```

## 関連ドキュメント

- [リモートアクセス・SSH Agent](docs/remote-access.md)
- [監視・復旧](docs/remote-access.md#監視と復旧)
- [Orca on WSL](https://orca.dev/docs/wsl-hosts)
