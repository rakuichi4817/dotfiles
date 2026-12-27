{ pkgs, ... }:
let
  # 起動直後は /nix が未マウントのため、macOS のシェルから待機する。
  waitForNix = args: [
    "/bin/sh" "-c" ''/bin/wait4path /nix/store && exec "$@"'' "wait-for-nix"
  ] ++ args;

  # Mac のメトリクスを収集し、ローカルの Prometheus に送る設定。
  # Nix はこの文字列から設定ファイルを生成する。
  collectorConfig = pkgs.writeText "otelcol-mac-mini.yaml" ''
    receivers:
      host_metrics:
        collection_interval: 15s
        scrapers:
          cpu:
          filesystem:
          load:
          memory:
          network:
          paging:
            metrics:
              system.paging.faults: {enabled: false}
              system.paging.operations: {enabled: false}
      host_metrics/process:
        collection_interval: 15s
        scrapers:
          process:
            # macOS の保護されたプロセスや収集中に終了した PID は一部取得できない。
            mute_process_all_errors: true
            # 匿名で参照できるため、実行ファイル名と PID だけを残す。
            resource_attributes:
              process.command: {enabled: false}
              process.command_line: {enabled: false}
              process.executable.path: {enabled: false}
              process.owner: {enabled: false}
              process.parent_pid: {enabled: false}
            metrics:
              process.disk.io: {enabled: false}
              process.memory.virtual: {enabled: false}
    processors:
      # OTLP のリソース属性を Prometheus の時系列ラベルにする。
      transform/process:
        metric_statements:
          - context: datapoint
            statements:
              - set(attributes["process_name"], resource.attributes["process.executable.name"])
              - set(attributes["pid"], resource.attributes["process.pid"])
      batch:
    exporters:
      otlphttp/prometheus:
        endpoint: http://127.0.0.1:9090/api/v1/otlp
    service:
      pipelines:
        metrics:
          receivers: [host_metrics]
          processors: [batch]
          exporters: [otlphttp/prometheus]
        metrics/process:
          receivers: [host_metrics/process]
          processors: [transform/process, batch]
          exporters: [otlphttp/prometheus]
  '';
  # Collector と GPU 収集スクリプトから OTLP で受信する。
  prometheusConfig = pkgs.writeText "prometheus-mac-mini.yml" ''
    global:
      scrape_interval: 15s
    scrape_configs: []
  '';
  # 保存先を作り、保持期間・サイズと待ち受け先を指定して起動する。
  startPrometheus = pkgs.writeShellScript "start-prometheus" ''
    mkdir -p /var/db/prometheus
    exec ${pkgs.prometheus}/bin/prometheus \
      --config.file=${prometheusConfig} \
      --storage.tsdb.path=/var/db/prometheus \
      --storage.tsdb.retention.time=15d \
      --storage.tsdb.retention.size=2GB \
      --web.listen-address=0.0.0.0:9090 \
      --web.enable-otlp-receiver
  '';
in {
  imports = [ ./grafana.nix ];
  _module.args.waitForNix = waitForNix;

  launchd.daemons.mac-gpu.serviceConfig = {
    UserName = "_www";
    ProgramArguments = waitForNix [ "${pkgs.python3}/bin/python3" "-I" "${./gpu.py}" ];
    RunAtLoad = true;
    StartInterval = 15;
  };

  # launchd は macOS の常駐プロセス管理機構。停止時には再起動を試みる。
  launchd.daemons.prometheus.serviceConfig = {
    ProgramArguments = waitForNix [ "${startPrometheus}" ];
    RunAtLoad = true;
    KeepAlive = true;
    StandardOutPath = "/var/log/prometheus.log";
    StandardErrorPath = "/var/log/prometheus.error.log";
  };
  # Collector も常駐させ、Prometheus へ継続的にメトリクスを送る。
  launchd.daemons.otelcol.serviceConfig = {
    ProgramArguments = waitForNix [
      "${pkgs.opentelemetry-collector-contrib}/bin/otelcol-contrib"
      "--config=${collectorConfig}"
    ];
    RunAtLoad = true;
    KeepAlive = true;
    StandardOutPath = "/var/log/otelcol.log";
    StandardErrorPath = "/var/log/otelcol.error.log";
  };
}
