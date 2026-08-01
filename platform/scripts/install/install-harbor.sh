#!/usr/bin/env bash
# -----------------------------------------------------------------------------
# install-harbor.sh — idempotent Harbor Helm install for air-gap environments
# -----------------------------------------------------------------------------

set -euo pipefail
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=../lib/common.sh
source "${SCRIPT_DIR}/../lib/common.sh"

NS="harbor"
RELEASE="harbor"
VALUES="${PLATFORM_ROOT}/helm/values/harbor-prod.yaml"
CHART="${PLATFORM_ROOT}/helm/charts/offline/harbor-1.16.2.tgz"
CHART_REF="${CHART}"

while [[ $# -gt 0 ]]; do
  case "$1" in
    --namespace) NS="$2"; shift 2 ;;
    --values) VALUES="$2"; shift 2 ;;
    --chart) CHART_REF="$2"; shift 2 ;;
    *) die "Unknown arg: $1" ;;
  esac
done

confirm_kube
require_file "$VALUES"
if [[ ! -f "$CHART_REF" ]]; then
  # Fall back to repo name if offline chart not present (air-gap should vendor)
  log_warn "Offline chart not found at ${CHART_REF}; expecting helm repo 'corp/harbor'"
  CHART_REF="corp/harbor"
fi

helm_upgrade_install "$RELEASE" "$CHART_REF" "$NS" -f "$VALUES"
log_info "Harbor install/upgrade complete"
kubectl -n "$NS" get pods,svc,ingress
