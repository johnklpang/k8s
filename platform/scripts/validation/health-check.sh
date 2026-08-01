#!/usr/bin/env bash
# -----------------------------------------------------------------------------
# health-check.sh — quick cluster/platform health summary
# -----------------------------------------------------------------------------

set -euo pipefail
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=../lib/common.sh
source "${SCRIPT_DIR}/../lib/common.sh"

confirm_kube
FAIL=0

check() {
  local desc="$1"; shift
  if "$@"; then
    log_info "OK  - ${desc}"
  else
    log_error "FAIL- ${desc}"
    FAIL=1
  fi
}

check "API reachable" kubectl get --raw='/readyz' >/dev/null
check "nodes Ready" bash -c '[[ $(kubectl get nodes --no-headers | grep -vc " Ready") -eq 0 ]]'
check "no CrashLoopBackOff" bash -c '! kubectl get pods -A --no-headers | grep -q CrashLoopBackOff'
check "no ImagePullBackOff" bash -c '! kubectl get pods -A --no-headers | grep -q ImagePullBackOff'

for ns in harbor gitlab argocd ingress-nginx monitoring; do
  if kubectl get ns "$ns" >/dev/null 2>&1; then
    check "pods Ready in ${ns}" bash -c "kubectl get pods -n ${ns} --no-headers | awk '{print \$3}' | grep -Ev 'Running|Completed' && exit 1 || exit 0"
  fi
done

exit "$FAIL"
