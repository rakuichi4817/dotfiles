# リモートアクセス：Tailscale・SSH・Bitwarden

## 接続構成

WindowsからTailscale経由でMac miniへSSH接続。SSHサーバーは公開鍵認証のみ。家庭内ネットワークやルーターの外部到達性は別途確認。Tailscaleの利用と、SSH接続をTailscaleだけに制限するファイアウォール設定は別。

### Tailscale

Mac miniとWindowsにTailscaleをインストールし、同じtailnetにログイン。MacではHomebrewの `tailscale-app` を導入。Windowsは[公式ダウンロード](https://tailscale.com/download/windows)を利用。

接続先のTailscale IPまたはMagicDNS名はTailscaleアプリで確認。再起動後の接続にはアプリの起動・ログインが必要。FileVault解除が必要な場合、遠隔接続前にローカル解除が必要なことあり。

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

| 画面 | Macから | Tailscale接続中の別端末から |
| --- | --- | --- |
| Grafana | `http://127.0.0.1:3000` | `http://<MacのTailscale IPまたはMagicDNS名>:3000` |
| Prometheus | `http://127.0.0.1:9090` | `http://<MacのTailscale IPまたはMagicDNS名>:9090` |

両方とも `0.0.0.0` で待ち受けるため、ファイアウォール次第でLANからもアクセス可能。Tailscale限定ではない。Prometheusは認証なし。Grafanaは匿名閲覧（Viewer）を有効にしている。到達できる人はダッシュボードの閲覧に加えてPrometheusへのクエリも実行できる。信頼できるネットワークからのみアクセスを許可すること。

自宅LANとTailscaleからの利用を想定。GrafanaのログインフォームとBasic認証を無効にし、初期管理者は作成しない。永続データは `/var/db/grafana/data` に保存される。

ホームの「Mac mini」でCPU使用率、メモリ、ディスク使用率、ネットワーク送受信速度を確認する。ネットワークは `en0` などの合計で、VPNの仮想インターフェースは含めない。ダッシュボードとデータソースは `macos/nix/grafana.nix` で管理する。起動できない場合は `launchctl print system/org.nixos.grafana` と `sudo tail /var/db/grafana/data/grafana{,.error}.log` で確認する。

下段にはディスク空き容量とスワップの推移、メモリ・CPUのプロセス別上位10件を表示する。スワップはmacOSが自動管理し、未確保なら合計も使用量も0になる。

- ランキングは表示期間の終了時点で集計する。過去の順位を見るには時間範囲の終了時刻を変更する。直近45秒にメモリのサンプルがないプロセスは除外する。
- メモリはプロセス単位の常駐メモリ（RSS）。共有領域を含むため、合計はMac全体の使用量とは一致しない。CPUは直近1分の平均で、1コアを使い切ると100%。複数コアを使うと100%を超える。
- macOSの保護対象など、情報を取得できないプロセスもある。プロセス名とPIDは匿名で参照可能。コマンドライン、フルパス、所有者は保存しない。
- 上位10件に絞るのは表示時のみ。収集対象のプロセスが多いほど時系列が増え、容量制限で15日より早く古いデータが削除される場合がある。

Mac停止中は監視も停止。外部に監視画面を直接公開せず、SSHのポート転送などを利用。FileVault解除とバックアップも別途考慮。
