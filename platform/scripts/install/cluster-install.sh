#!/usr/bin/env bash
# -----------------------------------------------------------------------------
# cluster-install.sh
# Purpose: High-level orchestrator for platform components AFTER kubeadm/Cilium
#          are already available. Idempotent; safe to re-run.
# -----------------------------------------------------------------------------

set -euo pipefail
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=../lib/common.sh
source "${SCRIPT_DIR}/../lib/common.sh"

SKIP_METALLB=0
SKIP_INGRESS=0
SKIP_CERT=0
SKIP_MINIO=0
SKIP_HARBOR=0
SKIP_GITLAB=0
SKIP_ARGOCD=0
SKIP_RUNNER=0
SKIP_MONITORING=0
SKIP_VELERO=0

while [[ $# -gt 0 ]]; do
  case "$1" in
    --skip-metallb) SKIP_METALLB=1; shift ;;
    --skip-ingress) SKIP_INGRESS=1; shift ;;
    --skip-cert-manager) SKIP_CERT=1; shift ;;
    --skip-minio) SKIP_MINIO=1; shift ;;
    --skip-harbor) SKIP_HARBOR=1; shift ;;
    --skip-gitlab) SKIP_GITLAB=1; shift ;;
    --skip-argocd) SKIP_ARGOCD=1; shift ;;
    --skip-runner) SKIP_RUNNER=1; shift ;;
    --skip-monitoring) SKIP_MONITORING=1; shift ;;
    --skip-velero) SKIP_VELERO=1; shift ;;
    *) die "Unknown arg: $1" ;;
  esac
done

confirm_kube
acquire_lock /tmp/platform-cluster-install.lock
log_info "Starting platform orchestration at $(ts)"

# Baseline namespaces
for ns in metallb-system ingress-nginx cert-manager minio harbor gitlab gitlab-runner argocd monitoring logging velero sealed-secrets; do
  "${SCRIPT_DIR}/create-namespace.sh" -n "$ns" --pss baseline || ensure_ns "$ns"
done

helm_install_if() {
  local flag="$1"; shift
  local release="$1"; shift
  local chart="$1"; shift
  local ns="$1"; shift
  local values="$1"; shift
  if [[ "$flag" == "1" ]]; then
    log_info "Skipping ${release}"
    return 0
  fi
  require_file "$values"
  local ref="$chart"
  [[ -f "$ref" ]] || ref="corp/$(basename "$chart" | sed 's/-[0-9].*//')"
  helm_upgrade_install "$release" "$ref" "$ns" -f "$values" "$@"
}

OFFLINE="${PLATFORM_ROOT}/helm/charts/offline"

if [[ "$SKIP_METALLB" != "1" ]]; then
  helm_install_if 0 metallb "${OFFLINE}/metallb-0.14.9.tgz" metallb-system \
    "${PLATFORM_ROOT}/helm/values/metallb-prod.yaml"
  kubectl apply -f "${PLATFORM_ROOT}/configs/metallb/" || true
fi

if [[ "$SKIP_INGRESS" != "1" ]]; then
  helm_install_if 0 ingress-nginx "${OFFLINE}/ingress-nginx-4.12.0.tgz" ingress-nginx \
    "${PLATFORM_ROOT}/helm/values/ingress-nginx-prod.yaml"
fi

if [[ "$SKIP_CERT" != "1" ]]; then
  helm_install_if 0 cert-manager "${OFFLINE}/cert-manager-v1.16.2.tgz" cert-manager \
    "${PLATFORM_ROOT}/helm/values/cert-manager-prod.yaml" --set crds.enabled=true
  kubectl apply -f "${PLATFORM_ROOT}/certs/cluster-issuer.yaml" || log_warn "ClusterIssuer not applied yet"
fi

if [[ "$SKIP_MINIO" != "1" ]]; then
  helm_install_if 0 minio "${OFFLINE}/minio-5.4.0.tgz" minio \
    "${PLATFORM_ROOT}/helm/values/minio-prod.yaml"
fi

[[ "$SKIP_HARBOR" == "1" ]] || "${SCRIPT_DIR}/install-harbor.sh"
[[ "$SKIP_GITLAB" == "1" ]] || "${SCRIPT_DIR}/install-gitlab.sh"
[[ "$SKIP_ARGOCD" == "1" ]] || "${SCRIPT_DIR}/install-argocd.sh"
[[ "$SKIP_RUNNER" == "1" ]] || log_warn "Runner skipped unless token secret exists — run install-runner.sh explicitly"
[[ "$SKIP_MONITORING" == "1" ]] || "${SCRIPT_DIR}/install-monitoring.sh"

if [[ "$SKIP_VELERO" != "1" ]]; then
  helm_install_if 0 velero "${OFFLINE}/velero-7.2.1.tgz" velero \
    "${PLATFORM_ROOT}/helm/values/velero-prod.yaml" || log_warn "Velero install deferred"
fi

log_info "Applying security baselines (best-effort)"
kubectl apply -f "${PLATFORM_ROOT}/security/network-policies/" || true
kubectl apply -f "${PLATFORM_ROOT}/security/pod-security/" || true

log_info "Platform orchestration finished at $(ts)"
"${PLATFORM_ROOT}/scripts/validation/verify-install.sh" || log_warn "Verification reported issues"
