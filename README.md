# dotfiles

Ubuntu on WSL と Mac mini の環境を Nix で管理する個人用の設定です。

| 環境 | 管理するもの |
|---|---|
| 共通 | Git、gh、mise、direnv、OpenCode、Zsh など |
| WSL | 共通の開発環境。Ubuntu の基本設定は apt を使用 |
| Mac | OS 設定、Bitwarden、VS Code、Docker Desktop、Google Chrome、Prometheus |

mise 本体は Nix、Node.js などのランタイムは mise で管理します。

## 初回導入：Ubuntu on WSL

### 1. 準備する

Ubuntu on WSL を用意し、systemd を有効にします。設定方法は [Microsoft の案内](https://learn.microsoft.com/windows/wsl/systemd)を参照してください。

Windows 側で Docker Desktop の WSL Integration も有効にします。WSL 内に Docker Engine はインストールしません。

### 2. リポジトリを取得し、初期準備をする

```bash
git clone https://github.com/rakuichi4817/dotfiles.git ~/dotfiles
cd ~/dotfiles
bash ./bootstrap-wsl.sh
```

Ubuntu の基本パッケージと日本語ロケールを準備し、Nix を導入します。完了後、ターミナルを開き直して `cd ~/dotfiles` を実行します。

### 3. 設定を適用する

既存の `~/.zshrc` がある場合は、中身を確認してバックアップしてください。Home Manager は既存ファイルを勝手に上書きせず、衝突すると停止します。

```bash
export SETUP_USER="$(id -un)"
nix --extra-experimental-features 'nix-command flakes' build \
  --impure --out-link result-home "path:$PWD#homeConfigurations.wsl.activationPackage"
./result-home/activate
```

ARM64 の WSL では、上のコマンドの前に `export SETUP_SYSTEM=aarch64-linux` を実行してください。

### 4. 導入後の確認

必要なら `chsh -s /usr/bin/zsh` でログインシェルを変更し、ログインし直します。`gh auth login` で GitHub にログインし、`docker version` で Docker Desktop との連携を確認します。

## 初回導入：Mac mini

### 1. 準備する

macOS の初期設定を済ませ、ターミナルで Command Line Tools を導入します。

```bash
xcode-select --install
```

SSH の設定も適用されるため、**先に接続元の公開鍵を Mac の `~/.ssh/authorized_keys` に登録**してください。パスワードでの SSH ログインは無効になります。初回作業は、Mac を直接操作できる状態で行ってください。

### 2. リポジトリを取得する

```bash
git clone https://github.com/rakuichi4817/dotfiles.git ~/dotfiles
cd ~/dotfiles
```

リポジトリは、後から設定の変更・更新に使うため残しておきます。

### 3. Nix と Homebrew を導入する

```bash
bash ./bootstrap-mac.sh
```

インストール後、ターミナルを開き直して `cd ~/dotfiles` を実行します。

### 4. 設定を適用する

既存の `~/.zshrc` がある場合は、中身を確認してバックアップしてください。Home Manager は既存ファイルを勝手に上書きせず、衝突すると停止します。

```bash
export SETUP_USER="$(id -un)"
nix --extra-experimental-features 'nix-command flakes' build \
  --impure "path:$PWD#darwinConfigurations.mac-mini.system"
sudo ./result/activate
```

Bitwarden・VS Code・Docker Desktop・Google Chrome が手動導入済みの場合も、Homebrew と衝突する可能性があります。適用前に確認してください。

### 5. 導入後の確認

- Docker Desktop を起動し、初回設定を済ませる。
- Bitwarden にログインする。
- パスキーを Bitwarden で利用する場合は、Bitwarden の「設定 → アプリ設定 → パスキープロバイダー → システム設定で管理」を開き、macOS の「一般 → 自動入力とパスワード」で Bitwarden を有効にする。この設定は Nix ではなく手動で行う。
- ログイン後、システム設定の「デスクトップとDock」でデフォルトの Web ブラウザが Google Chrome になっていることを確認する。macOS の確認画面が表示された場合は承認する。初回適用時に Chrome がまだ導入されていなかった場合は、ログアウトして再ログインする。
- `gh auth login` で GitHub にログインする。
- 公開鍵で SSH 接続できることを確認する。
- `http://127.0.0.1:9090` で Prometheus を確認する。

### Bitwarden SSH Agent

Bitwarden の設定で SSH Agent を有効にし、SSH 鍵を保管庫に作成または取り込んでください。GitHub で使う鍵の公開鍵は GitHub に登録します。Mac の GUI ログイン時に Bitwarden が起動し、Zsh は利用可能な Bitwarden の Agent を使います。保管庫の解除や鍵の使用確認が必要な場合があります。

#### 外部の接続元 PC での設定

この設定は **Mac mini ではなく、SSH 接続元の PC** で行います。接続元でも Bitwarden SSH Agent を有効にして SSH クライアントが使うように設定し、`ssh-add -l` で鍵を確認します。接続元の OS に応じた設定は [Bitwarden 公式手順](https://bitwarden.com/help/ssh-agent/)を参照してください。

接続元の `~/.ssh/config` に、Mac mini にだけ Agent を転送する設定を追加します。`HostName` は Mac mini の IP アドレスや Tailscale のマシン名、`User` は Mac mini 上のユーザー名に置き換えます。

```sshconfig
Host mac-mini
  HostName <Mac miniの接続先>
  User <Mac miniのユーザー名>
  ForwardAgent yes
```

接続元から `ssh mac-mini` で接続し、Mac mini 上で `ssh-add -l` と `ssh -T git@github.com` を実行して確認します。転送された Agent が優先され、鍵の使用確認は接続元の Bitwarden に表示されます。Agent 転送は信頼できる接続先にだけ有効にしてください。Mac 再起動後に GUI ログインしていなくても転送された Agent は利用できますが、FileVault の解除など SSH 接続自体の条件は別途必要です。既存の `IdentityAgent` 設定は `SSH_AUTH_SOCK` より優先されるため、必要に応じて確認してください。

## 両環境共通の確認

```bash
git --version
gh --version
gh stack --version
mise --version
direnv version
opencode --version
```

既存の Git 設定は変更しません。新しい環境では、必要に応じて名義を設定します。

```bash
git config --global user.name "rakuichi4817"
git config --global user.email "40784075+rakuichi4817@users.noreply.github.com"
```

以前インストールした mise や OpenCode が残っていると、Nix 版より優先される場合があります。`type -a mise opencode git` で確認してください。既存の設定やデータは、確認せずに削除しないでください。

## 設定と更新

| ファイル | 内容 |
|---|---|
| `common.nix` | 共通のツールと Zsh 設定 |
| `macos.nix` | Mac の OS 設定と Homebrew アプリ |
| `wsl.nix` | WSL の設定 |
| `monitoring.nix` | Mac の Prometheus と Collector |
| `flake.nix` / `flake.lock` | 設定の入口と依存バージョン |

設定を変更したら、各環境の「設定を適用する」のコマンドを再実行します。ユーザー名は `SETUP_USER` で渡すため、適用時には `--impure` が必要です。ホームディレクトリは Mac が `/Users/<ユーザー名>`、WSL が `/home/<ユーザー名>` であることを前提にしています。

Nix 管理のツールを更新するときは、リポジトリ内で次を実行し、`flake.lock` の差分を確認してから各環境で設定を再適用します。

```bash
nix --extra-experimental-features 'nix-command flakes' flake update
```

Nix 本体、Ubuntu の apt、Mac の Homebrew、mise が管理するランタイムの更新はそれぞれ別です。Nix で導入した mise 本体には `mise self-update` を使いません。

## Mac の監視と外部アクセス

Prometheus と OpenTelemetry Collector は Mac 上で常駐します。監視画面は `http://127.0.0.1:9090` で開けます。保存先は `/var/db/prometheus`、保持期間は 15 日、保存サイズの目安は 2 GB です。WAL などにより実際の使用量は超える場合があります。

外出先からの接続は Tailscale などのプライベート接続を推奨します。導入・認証は別途必要です。監視画面は直接公開せず、SSH のポート転送などで確認してください。

Mac 自体が止まると監視も止まります。バックアップや、再起動後の FileVault ロック解除も別途考慮してください。秘密鍵や認証情報は、このリポジトリに保存しないでください。
