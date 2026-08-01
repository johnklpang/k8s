#!/usr/bin/env bash
# -----------------------------------------------------------------------------
# install-argocd.sh — idempotent Argo CD Helm install + baseline AppProject
# -----------------------------------------------------------------------------

set -euo pipefail
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=../lib/common.sh
source "${SCRIPT_DIR}/../lib/common.sh"

NS="argocd"
RELEASE="argocd"
VALUES="${PLATFORM_ROOT}/helm/values/argocd-prod.yaml"
CHART_REF="${PLATFORM_ROOT}/helm/charts/offline/argo-cd-7.8.0.tgz"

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
[[ -f "$CHART_REF" ]] || CHART_REF="corp/argo-cd"

helm_upgrade_install "$RELEASE" "$CHART_REF" "$NS" -f "$VALUES"

# Apply projects / apps if present (idempotent kubectl apply)
if [[ -d "${PLATFORM_ROOT}/argocd/projects" ]]; then
  kubectl apply -f "${PLATFORM_ROOT}/argocd/projects/"
fi
if [[ -d "${PLATFORM_ROOT}/argocd/applications" ]]; then
  kubectl apply -f "${PLATFORM_ROOT}/argocd/applications/" || log_warn "Some Applications may wait for repo credentials"
fi

log_info "Argo CD install complete"
kubectl -n "$NS" get pods,svc,ingress
