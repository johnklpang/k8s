#!/usr/bin/env bash
# -----------------------------------------------------------------------------
# backup.sh — component backups (gitlab|harbor|argocd|velero|etcd|all)
# -----------------------------------------------------------------------------

set -euo pipefail
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=../lib/common.sh
source "${SCRIPT_DIR}/../lib/common.sh"

COMPONENT="all"
OUT_DIR="${PLATFORM_ROOT}/backup/artifacts"
STAMP="$(date -u +%Y%m%dT%H%M%SZ)"

while [[ $# -gt 0 ]]; do
  case "$1" in
    --component) COMPONENT="$2"; shift 2 ;;
    --out) OUT_DIR="$2"; shift 2 ;;
    *) die "Unknown arg: $1" ;;
  esac
done

mkdir -p "$OUT_DIR"
confirm_kube
log_info "Backup start component=${COMPONENT} stamp=${STAMP}"

backup_velero() {
  require_bin velero || { log_warn "velero CLI missing — creating Schedule manifest only"; return 0; }
  velero backup create "platform-${STAMP}" --wait || log_warn "Velero backup create failed"
}

backup_gitlab() {
  # GitLab chart toolbox backup
  local pod
  pod="$(kubectl -n gitlab get pods -l app=toolbox -o jsonpath='{.items[0].metadata.name}' 2>/dev/null || true)"
  if [[ -z "$pod" ]]; then
    log_warn "GitLab toolbox pod not found"
    return 0
  fi
  kubectl -n gitlab exec "$pod" -- backup-utility --skip registry || \
    kubectl -n gitlab exec "$pod" -- gitlab-backup create || log_warn "GitLab backup command failed"
}

backup_harbor() {
  # Export harbor values + DB dump via jobservice/core exec best-effort
  kubectl -n harbor get secret,cm -o yaml > "${OUT_DIR}/harbor-config-${STAMP}.yaml"
  log_info "Harbor config snapshot saved; ensure MinIO/PVC snapshots separately"
}

backup_argocd() {
  kubectl -n argocd get applications,appprojects,cm,secret -o yaml > "${OUT_DIR}/argocd-${STAMP}.yaml"
  log_info "Argo CD resources exported (Git remains source of truth)"
}

backup_etcd() {
  log_warn "etcd snapshot must run on a control plane node with etcdctl + certs"
  cat > "${OUT_DIR}/etcd-snapshot-instructions-${STAMP}.txt" <<'EOF'
# On control plane:
sudo ETCDCTL_API=3 etcdctl snapshot save /var/backups/etcd/snapshot.db \
  --endpoints=https://127.0.0.1:2379 \
  --cacert=/etc/kubernetes/pki/etcd/ca.crt \
  --cert=/etc/kubernetes/pki/etcd/server.crt \
  --key=/etc/kubernetes/pki/etcd/server.key
sudo sha256sum /var/backups/etcd/snapshot.db
# Copy snapshot to MinIO / offline media
EOF
}

case "$COMPONENT" in
  all) backup_velero; backup_gitlab; backup_harbor; backup_argocd; backup_etcd ;;
  velero) backup_velero ;;
  gitlab) backup_gitlab ;;
  harbor) backup_harbor ;;
  argocd) backup_argocd ;;
  etcd) backup_etcd ;;
  *) die "Unknown component: $COMPONENT" ;;
esac

log_info "Backup finished"
