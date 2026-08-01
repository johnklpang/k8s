#!/usr/bin/env bash
# -----------------------------------------------------------------------------
# create-namespace.sh — idempotent namespace creation with optional PSS labels
# -----------------------------------------------------------------------------

set -euo pipefail
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=../lib/common.sh
source "${SCRIPT_DIR}/../lib/common.sh"

NS=""
PSS="baseline" # privileged|baseline|restricted

while [[ $# -gt 0 ]]; do
  case "$1" in
    --namespace|-n) NS="$2"; shift 2 ;;
    --pss) PSS="$2"; shift 2 ;;
    *) die "Unknown arg: $1" ;;
  esac
done

[[ -n "$NS" ]] || die "--namespace required"
confirm_kube
ensure_ns "$NS"

kubectl label ns "$NS" \
  "pod-security.kubernetes.io/enforce=${PSS}" \
  "pod-security.kubernetes.io/audit=${PSS}" \
  "pod-security.kubernetes.io/warn=${PSS}" \
  --overwrite

log_info "Namespace ${NS} ready (PSS=${PSS})"
