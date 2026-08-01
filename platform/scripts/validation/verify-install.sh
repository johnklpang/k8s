#!/usr/bin/env bash
# -----------------------------------------------------------------------------
# verify-install.sh — post-install validation for air-gap GitOps platform
# -----------------------------------------------------------------------------

set -euo pipefail
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=../lib/common.sh
source "${SCRIPT_DIR}/../lib/common.sh"

AIRGAP_CHECK=0
while [[ $# -gt 0 ]]; do
  case "$1" in
    --airgap-check) AIRGAP_CHECK=1; shift ;;
    *) die "Unknown arg: $1" ;;
  esac
done

confirm_kube
FAIL=0
pass() { log_info "PASS: $*"; }
fail() { log_error "FAIL: $*"; FAIL=1; }

check_ns() {
  kubectl get ns "$1" >/dev/null 2>&1 && pass "namespace $1" || fail "namespace $1 missing"
}

check_deploy() {
  local ns="$1" d="$2"
  if kubectl -n "$ns" get deploy "$d" >/dev/null 2>&1; then
    local ready desired
    ready="$(kubectl -n "$ns" get deploy "$d" -o jsonpath='{.status.readyReplicas}' 2>/dev/null || echo 0)"
    desired="$(kubectl -n "$ns" get deploy "$d" -o jsonpath='{.status.replicas}' 2>/dev/null || echo 0)"
    [[ "${ready:-0}" == "${desired:-0}" && "${desired:-0}" != "0" ]] && pass "deploy ${ns}/${d} ready" || fail "deploy ${ns}/${d} not ready (${ready}/${desired})"
  else
    log_warn "deploy ${ns}/${d} not found (may use different name)"
  fi
}

log_info "=== Namespaces ==="
for ns in metallb-system ingress-nginx cert-manager harbor gitlab argocd monitoring; do
  check_ns "$ns"
done

log_info "=== PVCs ==="
# Bound or none pending
if kubectl get pvc -A --no-headers 2>/dev/null | grep -q Pending; then
  fail "one or more PVCs Pending"
else
  pass "no Pending PVCs"
fi

log_info "=== Ingress / LB ==="
kubectl get ingress -A >/dev/null && pass "can list Ingress" || fail "cannot list Ingress"

log_info "=== Certificates ==="
if kubectl get certificates -A >/dev/null 2>&1; then
  if kubectl get certificates -A -o jsonpath='{range .items[*]}{.metadata.namespace}/{.metadata.name}={.status.conditions[?(@.type=="Ready")].status}{"\n"}{end}' 2>/dev/null | grep -q False; then
    fail "certificate Not Ready present"
  else
    pass "certificates Ready (or none)"
  fi
fi

log_info "=== Component probes ==="
check_deploy ingress-nginx ingress-nginx-controller
check_deploy argocd argocd-server
# Harbor/GitLab chart names vary — check any pods in ns
for ns in harbor gitlab gitlab-runner; do
  if kubectl get ns "$ns" >/dev/null 2>&1; then
    if kubectl get pods -n "$ns" --no-headers 2>/dev/null | grep -vqE 'Running|Completed'; then
      fail "non-ready pods in ${ns}"
    else
      pass "pods healthy in ${ns} (or empty)"
    fi
  fi
done

log_info "=== DNS (from this host) ==="
for host in gitlab.corp.local registry.corp.local argocd.corp.local; do
  if getent hosts "$host" >/dev/null 2>&1 || dig +short "$host" >/dev/null 2>&1; then
    pass "resolves ${host}"
  else
    log_warn "cannot resolve ${host} from this host (may still work in-cluster)"
  fi
done

if [[ "$AIRGAP_CHECK" == "1" ]]; then
  log_info "=== Air-gap egress check ==="
  if curl -I --max-time 5 https://registry-1.docker.io/ >/dev/null 2>&1; then
    fail "Internet registry reachable — air-gap policy violated"
  else
    pass "public registry not reachable (expected)"
  fi
fi

"${SCRIPT_DIR}/health-check.sh" || FAIL=1

if [[ "$FAIL" -eq 0 ]]; then
  log_info "Verification SUCCESS"
else
  die "Verification FAILED — see errors above"
fi
