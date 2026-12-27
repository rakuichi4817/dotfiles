# リモートアクセス：Tailscale・SSH・Bitwarden

## 接続構成

WindowsからTailscale経由でMac miniへSSH接続。SSHサーバーは公開鍵認証のみ。家庭内ネットワークやルーターの外部到達性は別途確認。Tailscaleの利用と、SSH接続をTailscaleだけに制限するファイアウォール設定は別。

### Tailscale

Mac mini、Windows、iPhoneを同じtailnetに登録する。MacではHomebrewの `tailscale-app` を導入。Windowsは[公式ダウンロード](https://tailscale.com/download/windows)を利用。

端末の承認とアクセス制御（Grants）はTailscaleの管理画面で設定する。Nixの設定を適用しても、このポリシーは更新されない。

| 接続元 | 接続先 | 許可するTCPポート |
| --- | --- | --- |
| iPhone | Mac mini | 80（HTTPSへの転送）、443（ホーム画面・ブログ）、4096（OpenCode） |
| Windows | Mac mini | 22（macOS標準のSSH）、80、443、4096 |

Mac miniからWindowsやiPhoneへの新規接続は許可しない。ブログはHTTPS経由で閲覧できるが、Hugoの1313番への直接接続は許可しない。自宅LAN経由の通信はこのポリシーの対象外。

#### 初回設定・端末の交換

1. [Device management](https://console.tailscale.com/admin/settings/device-management)で **Manually approve new devices** を有効にする。
2. 新しい端末でログインし、[Machines](https://console.tailscale.com/admin/machines)で端末と所有者を確認して承認する。再登録時はTailscale IPv4（`100.x.x.x`）が変わっていないか確認する。
3. [JSON editor](https://console.tailscale.com/admin/acls/file)で現在のポリシーを控える。
   - 初回：[設定例](../config/tailscale/policy.hujson.example)の `<IPHONE_IPV4>`、`<WINDOWS_IPV4>`、`<MAC_MINI_IPV4>` をすべて各端末のTailscale IPv4に置き換え、`grants` を反映する。
   - 端末の交換時：既存のルールで該当するIPだけを更新する。
4. `grants` と `acls` に全通信を許可するルールが残っていないか確認して保存する。許可は合算されるため、全許可を残したまま個別のルールを追加しても制限はかからない。ほかの設定は保持する。

実際のIPや認証キーはリポジトリに保存しない。機種変更後は使わなくなった端末をMachinesから削除する。

接続先にはMac miniのTailscale IPまたはMagicDNS名を使う。Mac miniの再起動後はTailscaleの起動・ログインが必要。FileVaultの解除にローカル操作が必要な場合がある。

## Mac miniへSSH接続

BitwardenにMac miniログイン用SSH鍵を作成し、公開鍵をMac miniの `~/.ssh/authorized_keys` に登録。GitHub用鍵と分けると用途ごとに失効可能。秘密鍵はMac miniやリポジトリにコピーしない。

Windows PowerShellから接続。

```powershell
ssh <Mac miniのユーザー名>@<Tailscale IPまたはMagicDNS名>
```

初回はホスト鍵の確認が表示される。指紋を確認してから登録。

## Bitwarden SSH Agent

Mac miniのBitwardenデスクトップアプリはGUIログイン後に起動し、ローカル作業時のSSH Agentとして利用。BitwardenでSSH Agentを有効化し、鍵使用時の承認頻度を選択。保管庫ロック中は解除を求められる場合あり。

### WindowsからAgentを転送する

Windows側でBitwarden SSH AgentをWindows OpenSSHから利用可能にする。Bitwarden公式の[SSH Agent手順](https://bitwarden.com/help/ssh-agent/)を参照。PowerShellで `ssh-add -l` を実行し、鍵を確認。

接続元Windowsの `%USERPROFILE%\.ssh\config` にMac mini専用の設定を追加。

```sshconfig
Host mac-mini
  HostName <Mac miniのTailscale IPまたはMagicDNS名>
  User <Mac miniのユーザー名>
  ForwardAgent yes
```

```powershell
ssh mac-mini
```

SSH接続後、Mac mini上で以下を実行し、転送AgentとGitHub認証を確認。

```sh
ssh-add -l
ssh -T git@github.com
```

Agent転送では接続先から接続元Agentへ署名要求を出せるため、信頼する接続先だけに有効化。Mac miniでは転送Agentがある場合に優先。

## WSLから使う場合

WSL2ではWindowsのnamed pipeとWSLのUnix socketを中継する。Windows PowerShellで以下を実行し、WSLターミナルを開き直す。

```powershell
winget install --id albertony.npiperelay --exact
```

WindowsでBitwardenデスクトップアプリを起動・ロック解除し、SSH Agentを有効化。WSLでは `wsl/bootstrap.sh` が `socat` を導入する。既にセットアップ済みなら `sudo apt install socat` でも導入できる。

```bash
command -v npiperelay.exe
```

パスが表示されない場合はWindowsでのインストール先とWSLのPATHを確認する。中継は初期状態では無効。Bitwardenを使う環境で `bash ./wsl/bootstrap.sh --bitwarden` を実行して有効化する。オプションなしの再実行では現在の設定を維持する。セットアップがコピーしたZsh設定では追加設定は不要。

独自のZsh設定やBashを使う場合は、以下を `~/.zshrc` または `~/.bashrc` に追加する。

```sh
[ ! -f "$HOME/.config/dotfiles/bitwarden-agent-enabled" ] || source "$HOME/.config/dotfiles/bitwarden-agent.sh"
```

新しいターミナルで `ssh-add -l` を実行して鍵を確認。鍵使用時にはBitwarden側で承認が必要な場合がある。秘密鍵をWSLにコピーせずWindowsに署名を依頼する。ソケットの `mode=600` は他のLinuxユーザーからの利用を制限するが、同じユーザーのプログラムは利用できるためBitwardenの承認画面も確認する。

無効にするには `bash ./wsl/bootstrap.sh --no-bitwarden` を実行し、新しいターミナルを開く。起動済みの中継や既存のシェルの環境変数はそのまま残る。

## 監視と復旧

Mac上でOpenTelemetry Collector、Prometheus、Grafanaがlaunchdで常駐。Collectorが15秒ごとに収集し、Prometheusに送信する。Prometheusの保存先は `/var/db/prometheus`。保持期間は15日、保存サイズの目安は2 GB。WALなどにより実使用量が上限を超える場合あり。

| 画面 | Mac miniから | Tailscale経由の直接接続 |
| --- | --- | --- |
| Grafana | homelab 適用後は `https://<DOMAIN>/grafana/` | 3000番への直接接続は不可 |
| Prometheus | `http://127.0.0.1:9090` | 許可しない |

Grafana はループバックで匿名閲覧（Viewer）を許可する。初回は `http://127.0.0.1:3000/` で利用できる。homelab の `monitoring/install.sh` が `/var/db/grafana/root-url` を設定した後は、Tailscale Serve と Caddy の本人限定ルートを使う。Nix の再適用でもこのファイルを保持する。Prometheus は引き続き認証なしで `0.0.0.0:9090` を使うため、信頼できるネットワークからのみ接続を許可すること。

GrafanaのログインフォームとBasic認証を無効にし、初期管理者は作成しない。永続データは `/var/db/grafana/data` に保存される。

ホームの「Mac mini · システム」と Prometheus データソースは `macos/nix/grafana.nix` で管理する。External フォルダの Caddy、通信先と Loki データソースは homelab 側で管理する。3枚は `homelab` タグで相互にリンクする。起動できない場合は `launchctl print system/org.nixos.grafana` と `sudo tail /var/db/grafana/data/grafana{,.error}.log` で確認する。

`org.nixos.mac-gpu` が15秒ごとに `macos/nix/gpu.py` を起動する。`ioreg` から取得した Mac 全体の GPU 使用率、使用中・割り当て済みの共有メモリと、`sysctl` のメモリプレッシャー（1 正常、2 警告、4 危険）を Prometheus の OTLP 受信口へ送る。GPU メモリはシステムメモリと重複するため合算しない。ネットワークは `en0` などの合計で、VPN の仮想インターフェースは含めない。

下段にはディスク空き容量とスワップの推移、メモリ・CPUのプロセス別上位10件を表示する。スワップはmacOSが自動管理し、未確保なら合計も使用量も0になる。

- ランキングは表示期間の終了時点で集計する。過去の順位を見るには時間範囲の終了時刻を変更する。直近45秒にメモリのサンプルがないプロセスは除外する。
- メモリはプロセス単位の常駐メモリ（RSS）。共有領域を含むため、合計はMac全体の使用量とは一致しない。CPUは直近1分の平均で、1コアを使い切ると100%。複数コアを使うと100%を超える。
- macOSの保護対象など、情報を取得できないプロセスもある。プロセス名とPIDは匿名で参照可能。コマンドライン、フルパス、所有者は保存しない。
- 上位10件に絞るのは表示時のみ。収集対象のプロセスが多いほど時系列が増え、容量制限で15日より早く古いデータが削除される場合がある。

Mac停止中は監視も停止。外部に監視画面を直接公開せず、SSHのポート転送などを利用。FileVault解除とバックアップも別途考慮。
