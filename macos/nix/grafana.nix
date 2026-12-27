{ pkgs, waitForNix, ... }:
let
  base = "/var/db/grafana";
  datasource = { type = "prometheus"; uid = "mac-prometheus"; };
  target = refId: legendFormat: expr: { inherit refId legendFormat expr; };
  # 既存のパネル ID とリンクを保ったまま、CPU と GPU を上段に並べる。
  order = [ 1 9 2 10 5 11 3 6 7 8 4 ];
  panel = id: title: unit: targets:
    let pos = pkgs.lib.lists.findFirstIndex (n: n == id) (throw "Missing panel ${toString id}") order;
    in {
    inherit id title datasource targets;
    type = "timeseries";
    gridPos = {
      x = if pkgs.lib.mod pos 2 == 0 then 0 else 12;
      y = builtins.div pos 2 * 10;
      w = if id == 4 then 24 else 12;
      h = 10;
    };
    fieldConfig.defaults = { inherit unit; min = 0; }
      // (if unit == "percent" then { max = 100; } else {});
    options.legend = {
      displayMode = "table";
      placement = "bottom";
      calcs = [ "lastNotNull" ];
    };
  };
  # 範囲クエリだと各時点の上位が混ざるので、表示期間の末尾で順位を決める。
  ranking = id: title: unit: expr:
    (panel id title unit [
      ((target "A" "{{process_name}} ({{pid}})" "topk(10, ${expr})") // {
        instant = true;
        range = false;
      })
    ]) // {
      type = "bargauge";
      options = {
        orientation = "horizontal";
        displayMode = "basic";
        reduceOptions = { calcs = [ "lastNotNull" ]; values = false; };
      };
    };
  # macOS の CPU 時間は全コアの累計。idle 以外が占める割合を表示する。
  cpu = "system_cpu_time_seconds_total";
  disk = "system_filesystem_usage_bytes";
  dashboard = pkgs.writeTextDir "mac-mini.json" (builtins.toJSON {
    uid = "mac-mini";
    title = "Mac mini · システム";
    tags = [ "homelab" ];
    links = [{
      type = "dashboards"; title = "監視"; tags = [ "homelab" ];
      asDropdown = false; keepTime = true; includeVars = false;
    }];
    schemaVersion = 39;
    refresh = "15s";
    time = { from = "now-3h"; to = "now"; };
    panels = [
      (panel 1 "CPU 使用率" "percent" [
        (target "A" "使用率" ''100 * sum(rate(${cpu}{state!="idle"}[$__rate_interval])) / sum(rate(${cpu}[$__rate_interval]))'')
      ])
      (panel 9 "GPU 使用率（Mac 全体）" "percent" [
        (target "A" "GPU" "mac_gpu_utilization_percent and (timestamp(mac_gpu_utilization_percent) > time() - 45)")
      ])
      (panel 10 "GPU のユニファイドメモリ" "bytes" [
        (target "A" "使用中" "mac_gpu_memory_in_use_bytes")
        (target "B" "割り当て済み" "mac_gpu_memory_allocated_bytes")
      ])
      (panel 11 "メモリプレッシャー（1 正常・2 警告・4 危険）" "short" [
        (target "A" "圧迫度" "mac_memory_pressure_level")
      ])
      (panel 2 "メモリ" "bytes" [
        (target "A" "使用中" ''system_memory_usage_bytes{state="used"}'')
        (target "B" "未使用" ''system_memory_usage_bytes{state="free"}'')
        (target "C" "非アクティブ" ''system_memory_usage_bytes{state="inactive"}'')
      ])
      # APFS の複数マウントを合算すると同じ容量を重複して数える。
      (panel 3 "ディスク使用率（/）" "percent" [
        (target "A" "使用率" ''100 * sum(${disk}{mountpoint="/",state="used"}) / sum(${disk}{mountpoint="/"})'')
      ])
      (panel 4 "ネットワーク（en 系インターフェース合計）" "Bps" [
        (target "A" "受信" ''sum(rate(system_network_io_bytes_total{device=~"en[0-9]+",direction="receive"}[$__rate_interval]))'')
        (target "B" "送信" ''sum(rate(system_network_io_bytes_total{device=~"en[0-9]+",direction="transmit"}[$__rate_interval]))'')
      ])
      (panel 5 "スワップ（macOS が自動確保）" "bytes" [
        (target "A" "使用中" ''sum(system_paging_usage_bytes{state="used"})'')
        (target "B" "確保済み合計" ''sum(system_paging_usage_bytes{state=~"used|free"})'')
      ])
      (panel 6 "ディスク空き容量（/）" "bytes" [
        (target "A" "空き" ''${disk}{mountpoint="/",state="free"}'')
      ])
      (ranking 7 "プロセス別メモリ TOP 10（RSS）" "bytes"
        ''process_memory_usage_bytes{pid!=""} and (timestamp(process_memory_usage_bytes{pid!=""}) > time() - 45)'')
      (ranking 8 "プロセス別 CPU TOP 10（直近1分・1コア = 100%）" "percentunit"
        ''sum by (process_name, pid) (rate(process_cpu_time_seconds_total{pid!="",state=~"user|system"}[1m])) and on (pid, process_name) (timestamp(process_memory_usage_bytes{pid!=""}) > time() - 45)'')
    ];
  });
  provisioning = pkgs.symlinkJoin {
    name = "grafana-provisioning";
    postBuild = "mkdir -p $out/plugins $out/alerting";
    paths = [
      (pkgs.writeTextDir "datasources/prometheus.yaml" ''
        apiVersion: 1
        datasources:
          - name: Prometheus
            uid: ${datasource.uid}
            type: prometheus
            access: proxy
            url: http://127.0.0.1:9090
            isDefault: true
            editable: false
            jsonData:
              timeInterval: 15s
      '')
      (pkgs.writeTextDir "dashboards/mac.yaml" ''
        apiVersion: 1
        providers:
          - name: Mac mini
            type: file
            options:
              path: ${dashboard}
          - name: External
            type: file
            folder: External
            options:
              path: ${base}/dashboards
      '')
    ];
  };
  plugins = pkgs.linkFarm "grafana-plugins" {
    prometheus = pkgs.grafanaPlugins.prometheus;
    loki = pkgs.grafanaPlugins.loki;
  };
  config = pkgs.writeText "grafana.ini" ''
    [paths]
    data = ${base}/data
    plugins = ${plugins}
    logs = ${base}/data/logs
    provisioning = ${base}/provisioning
    [server]
    http_addr = 127.0.0.1
    http_port = 3000
    root_url = $__file{${base}/root-url}
    serve_from_sub_path = false
    [security]
    disable_initial_admin_creation = true
    secret_key = $__file{${base}/secret-key}
    [users]
    allow_sign_up = false
    [auth]
    disable_login_form = true
    [auth.basic]
    enabled = false
    [auth.anonymous]
    enabled = true
    org_role = Viewer
    [dashboards]
    default_home_dashboard_path = ${dashboard}/mac-mini.json
    [log]
    mode = console
    [plugins]
    preinstall_disabled = true
  '';
in {
  # 秘密情報は Nix store に含めず、初回適用時にだけ生成する。
  system.activationScripts.extraActivation.text = ''
    (
      set -eu
      umask 077
      /usr/bin/install -d -o root -g _www -m 0750 ${base}
      /usr/bin/install -d -o _www -g _www -m 0700 ${base}/data
      if [ ! -s ${base}/root-url ]; then
        echo http://127.0.0.1:3000/ > ${base}/root-url
        chown root:_www ${base}/root-url
        chmod 0640 ${base}/root-url
      fi
    # 外部の定義は管理者が配置し、Grafana には読み取りだけを許可する。
    /usr/bin/install -d -o root -g _www -m 0750 \
      ${base}/dashboards ${base}/provisioning ${base}/provisioning/datasources
    for part in dashboards plugins alerting datasources/prometheus.yaml; do
      /bin/ln -sfn "${provisioning}/$part" "${base}/provisioning/$part"
    done
    if [ ! -s ${base}/secret-key ]; then
        /usr/bin/openssl rand -hex 32 > ${base}/secret-key
      fi
      chown root:_www ${base}/secret-key
      chmod 0640 ${base}/secret-key
    )
  '';
  launchd.daemons.grafana.serviceConfig = {
    UserName = "_www";
    ProgramArguments = waitForNix [
      "${pkgs.grafana}/bin/grafana" "server"
      "--homepath=${pkgs.grafana}/share/grafana"
      "--config=${config}"
    ];
    RunAtLoad = true;
    KeepAlive = true;
    # launchd は _www の権限でログファイルを開く。
    StandardOutPath = "${base}/data/grafana.log";
    StandardErrorPath = "${base}/data/grafana.error.log";
  };
}
