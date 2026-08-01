# Phase 15 — Monitoring & Logging

## Stack

| Component | Role |
|-----------|------|
| Prometheus | Metrics + Alertmanager |
| Grafana | Dashboards |
| Loki | Log aggregation |
| Fluent Bit | Log shipper DaemonSet |
| OpenSearch | Search / long-term log analytics (optional alongside Loki) |
| Metrics Server | HPA resource metrics |

Install: `./platform/scripts/install/install-monitoring.sh`

Values: `platform/monitoring/values/`.

## Dashboards to provision

Cluster, Node, Pod, API Server, etcd, Ingress, Persistent Volumes, GitLab, Argo CD, Runner, Harbor.

JSON sources: `platform/monitoring/dashboards/`.

## Alerting

Alertmanager routes to internal email/SMTP or on-call webhook inside the air-gap. Alert rules: `platform/monitoring/alerts/`.

## Air-gap notes

- Preload Grafana dashboard ConfigMaps (no grafana.com)
- Mirror `quay.io/prometheus/*`, `grafana/grafana`, `fluent/fluent-bit`, etc. into Harbor
- OpenSearch images and plugins must be vendored

Proceed to [Phase 16 — Security](16-security.md).
