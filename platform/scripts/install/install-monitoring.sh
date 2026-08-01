#!/usr/bin/env bash
# -----------------------------------------------------------------------------
# install-monitoring.sh — Prometheus/Grafana + Loki/Fluent Bit (+ optional OpenSearch)
# -----------------------------------------------------------------------------

set -euo pipefail
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=../lib/common.sh
source "${SCRIPT_DIR}/../lib/common.sh"

NS="monitoring"
LOG_NS="logging"
VALUES_PROM="${PLATFORM_ROOT}/monitoring/values/kube-prometheus-stack-prod.yaml"
VALUES_LOKI="${PLATFORM_ROOT}/monitoring/values/loki-prod.yaml"
VALUES_FB="${PLATFORM_ROOT}/monitoring/values/fluent-bit-prod.yaml"
INSTALL_OPENSEARCH="${INSTALL_OPENSEARCH:-1}"

confirm_kube

PROM_CHART="${PLATFORM_ROOT}/helm/charts/offline/kube-prometheus-stack-67.5.0.tgz"
[[ -f "$PROM_CHART" ]] || PROM_CHART="corp/kube-prometheus-stack"
require_file "$VALUES_PROM"
helm_upgrade_install "kube-prometheus-stack" "$PROM_CHART" "$NS" -f "$VALUES_PROM"

if [[ -f "$VALUES_LOKI" ]]; then
  LOKI_CHART="${PLATFORM_ROOT}/helm/charts/offline/loki-6.24.0.tgz"
  [[ -f "$LOKI_CHART" ]] || LOKI_CHART="corp/loki"
  helm_upgrade_install "loki" "$LOKI_CHART" "$LOG_NS" -f "$VALUES_LOKI"
fi

if [[ -f "$VALUES_FB" ]]; then
  FB_CHART="${PLATFORM_ROOT}/helm/charts/offline/fluent-bit-0.47.0.tgz"
  [[ -f "$FB_CHART" ]] || FB_CHART="corp/fluent-bit"
  helm_upgrade_install "fluent-bit" "$FB_CHART" "$LOG_NS" -f "$VALUES_FB"
fi

if [[ "$INSTALL_OPENSEARCH" == "1" ]]; then
  OS_VALUES="${PLATFORM_ROOT}/monitoring/values/opensearch-prod.yaml"
  if [[ -f "$OS_VALUES" ]]; then
    OS_CHART="${PLATFORM_ROOT}/helm/charts/offline/opensearch-2.29.0.tgz"
    [[ -f "$OS_CHART" ]] || OS_CHART="corp/opensearch"
    helm_upgrade_install "opensearch" "$OS_CHART" "$LOG_NS" -f "$OS_VALUES"
  fi
fi

# Load dashboards if present
if [[ -d "${PLATFORM_ROOT}/monitoring/dashboards" ]]; then
  kubectl -n "$NS" apply -f "${PLATFORM_ROOT}/monitoring/dashboards/" || log_warn "Dashboard apply skipped/partial"
fi

log_info "Monitoring stack install complete"
kubectl -n "$NS" get pods
kubectl -n "$LOG_NS" get pods 2>/dev/null || true
