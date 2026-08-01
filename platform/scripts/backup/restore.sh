#!/usr/bin/env bash
# -----------------------------------------------------------------------------
# restore.sh — restore procedures wrapper (velero|gitlab|harbor|argocd)
# -----------------------------------------------------------------------------

set -euo pipefail
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=../lib/common.sh
source "${SCRIPT_DIR}/../lib/common.sh"

COMPONENT=""
BACKUP_ID=""

while [[ $# -gt 0 ]]; do
  case "$1" in
    --component) COMPONENT="$2"; shift 2 ;;
    --id) BACKUP_ID="$2"; shift 2 ;;
    *) die "Unknown arg: $1" ;;
  esac
done

[[ -n "$COMPONENT" ]] || die "--component required"
confirm_kube

case "$COMPONENT" in
  velero)
    [[ -n "$BACKUP_ID" ]] || die "--id <velero-backup-name> required"
    require_bin velero
    log_warn "Restoring Velero backup ${BACKUP_ID} — validate in non-prod first"
    velero restore create "restore-${BACKUP_ID}-$(date +%s)" --from-backup "$BACKUP_ID" --wait
    ;;
  gitlab)
    [[ -n "$BACKUP_ID" ]] || die "--id <gitlab-backup-timestamp> required"
    pod="$(kubectl -n gitlab get pods -l app=toolbox -o jsonpath='{.items[0].metadata.name}')"
    kubectl -n gitlab exec "$pod" -- backup-utility --restore -t "$BACKUP_ID" || \
      die "GitLab restore failed — consult runbooks/04-restore.md"
    ;;
  harbor)
    log_warn "Harbor restore is multi-step (DB + blobs). See runbooks/04-restore.md"
    ;;
  argocd)
    [[ -n "$BACKUP_ID" ]] || die "--id <file.yaml> required"
    require_file "$BACKUP_ID"
    kubectl apply -f "$BACKUP_ID"
    ;;
  *) die "Unsupported component: $COMPONENT" ;;
esac

log_info "Restore workflow completed for ${COMPONENT}"
