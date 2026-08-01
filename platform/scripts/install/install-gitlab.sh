#!/usr/bin/env bash
# -----------------------------------------------------------------------------
# install-gitlab.sh — idempotent GitLab CE Helm install (air-gap)
# -----------------------------------------------------------------------------

set -euo pipefail
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=../lib/common.sh
source "${SCRIPT_DIR}/../lib/common.sh"

NS="gitlab"
RELEASE="gitlab"
VALUES="${PLATFORM_ROOT}/helm/values/gitlab-prod.yaml"
CHART_REF="${PLATFORM_ROOT}/helm/charts/offline/gitlab-8.8.0.tgz"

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
[[ -f "$CHART_REF" ]] || CHART_REF="corp/gitlab"

# GitLab chart is large — extend wait via helm --timeout already in helper
helm_upgrade_install "$RELEASE" "$CHART_REF" "$NS" -f "$VALUES" --timeout 60m
log_info "GitLab install/upgrade submitted/completed"
kubectl -n "$NS" get pods,svc,ingress 2>/dev/null || true

# Surface initial root password when present
if kubectl -n "$NS" get secret gitlab-gitlab-initial-root-password >/dev/null 2>&1; then
  log_info "Initial root password secret: gitlab-gitlab-initial-root-password"
fi
