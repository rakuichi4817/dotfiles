{ pkgs, ... }:
let
  # Mac のメトリクスを収集し、ローカルの Prometheus に送る設定。
  # Nix はこの文字列から設定ファイルを生成する。
  collectorConfig = pkgs.writeText "otelcol-mac-mini.yaml" ''
    receivers:
      hostmetrics:
        collection_interval: 15s
        scrapers:
          cpu:
          filesystem:
          load:
          memory:
          network:
    processors:
      batch:
    exporters:
      otlphttp/prometheus:
        endpoint: http://127.0.0.1:9090/api/v1/otlp
    service:
      pipelines:
        metrics:
          receivers: [hostmetrics]
          processors: [batch]
          exporters: [otlphttp/prometheus]
  '';
  # メトリクスは Collector から受信するため、外部へのスクレイプ先は設けない。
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
      --web.listen-address=127.0.0.1:9090 \
      --web.enable-otlp-receiver
  '';
in {
  # launchd は macOS の常駐プロセス管理機構。停止時には再起動を試みる。
  launchd.daemons.prometheus.serviceConfig = {
    ProgramArguments = [ "${startPrometheus}" ];
    RunAtLoad = true;
    KeepAlive = true;
    StandardOutPath = "/var/log/prometheus.log";
    StandardErrorPath = "/var/log/prometheus.error.log";
  };
  # Collector も常駐させ、Prometheus へ継続的にメトリクスを送る。
  launchd.daemons.otelcol.serviceConfig = {
    ProgramArguments = [
      "${pkgs.opentelemetry-collector-contrib}/bin/otelcol-contrib"
      "--config=${collectorConfig}"
    ];
    RunAtLoad = true;
    KeepAlive = true;
    StandardOutPath = "/var/log/otelcol.log";
    StandardErrorPath = "/var/log/otelcol.error.log";
  };
}
