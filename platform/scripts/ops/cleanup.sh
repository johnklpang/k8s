#!/usr/bin/env bash
# -----------------------------------------------------------------------------
# cleanup.sh — safe cleanup helpers (images on nodes, completed jobs, old replicasets)
# Does NOT delete PVCs or namespaces unless explicitly requested.
# -----------------------------------------------------------------------------

set -euo pipefail
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=../lib/common.sh
source "${SCRIPT_DIR}/../lib/common.sh"

MODE="jobs"
DRY_RUN=1

while [[ $# -gt 0 ]]; do
  case "$1" in
    --mode) MODE="$2"; shift 2 ;;
    --execute) DRY_RUN=0; shift ;;
    *) die "Unknown arg: $1" ;;
  esac
done

confirm_kube

run() {
  if [[ "$DRY_RUN" == "1" ]]; then
    log_info "DRY-RUN: $*"
  else
    log_info "EXEC: $*"
    eval "$@"
  fi
}

case "$MODE" in
  jobs)
    run "kubectl delete jobs -A --field-selector status.successful=1"
    ;;
  replicasets)
    run "kubectl get rs -A --no-headers | awk '\$3==\\\"0\\\" && \$4==\\\"0\\\" && \$5==\\\"0\\\" {print \$1,\$2}' | while read -r ns name; do kubectl -n \$ns delete rs \$name; done"
    ;;
  *)
    die "Unsupported mode: $MODE (jobs|replicasets)"
    ;;
esac

log_info "Cleanup finished (dry_run=${DRY_RUN})"
