#!/usr/bin/env bash
# -----------------------------------------------------------------------------
# rollback.sh — helm rollback to previous or specific revision
# -----------------------------------------------------------------------------

set -euo pipefail
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=../lib/common.sh
source "${SCRIPT_DIR}/../lib/common.sh"

NS=""
RELEASE=""
REVISION=""

while [[ $# -gt 0 ]]; do
  case "$1" in
    --namespace|-n) NS="$2"; shift 2 ;;
    --release) RELEASE="$2"; shift 2 ;;
    --revision) REVISION="$2"; shift 2 ;;
    *) die "Unknown arg: $1" ;;
  esac
done

[[ -n "$NS" && -n "$RELEASE" ]] || die "--namespace and --release required"
confirm_kube
require_bin helm

helm -n "$NS" history "$RELEASE"
if [[ -n "$REVISION" ]]; then
  helm -n "$NS" rollback "$RELEASE" "$REVISION" --wait
else
  helm -n "$NS" rollback "$RELEASE" --wait
fi
log_info "Rollback complete for ${RELEASE}"
