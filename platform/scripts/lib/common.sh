#!/usr/bin/env bash
# -----------------------------------------------------------------------------
# common.sh — shared helpers for air-gap platform automation
# Purpose: logging, retries, validation, and idempotent kubectl/helm wrappers
# -----------------------------------------------------------------------------

set -euo pipefail

# Prevent double-sourcing
if [[ "${PLATFORM_COMMON_LOADED:-0}" == "1" ]]; then
  return 0 2>/dev/null || exit 0
fi
PLATFORM_COMMON_LOADED=1

# Colors (disabled when not a TTY or NO_COLOR is set)
if [[ -t 1 && -z "${NO_COLOR:-}" ]]; then
  C_RESET=$'\033[0m'
  C_INFO=$'\033[0;32m'
  C_WARN=$'\033[0;33m'
  C_ERR=$'\033[0;31m'
  C_DBG=$'\033[0;36m'
else
  C_RESET=""; C_INFO=""; C_WARN=""; C_ERR=""; C_DBG=""
fi

log_info()  { printf '%s[INFO ]%s %s\n'  "$C_INFO" "$C_RESET" "$*"; }
log_warn()  { printf '%s[WARN ]%s %s\n'  "$C_WARN" "$C_RESET" "$*" >&2; }
log_error() { printf '%s[ERROR]%s %s\n'  "$C_ERR"  "$C_RESET" "$*" >&2; }
log_debug() { [[ "${DEBUG:-0}" == "1" ]] && printf '%s[DEBUG]%s %s\n' "$C_DBG" "$C_RESET" "$*" || true; }

die() { log_error "$*"; exit 1; }

# Resolve repository root (platform/..)
script_dir() {
  local src="${BASH_SOURCE[1]:-${BASH_SOURCE[0]}}"
  cd "$(dirname "$src")" && pwd
}

repo_root() {
  local d
  d="$(cd "$(dirname "${BASH_SOURCE[0]}")/../../.." && pwd)"
  printf '%s\n' "$d"
}

PLATFORM_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
REPO_ROOT="$(cd "${PLATFORM_ROOT}/.." && pwd)"

require_bin() {
  local b
  for b in "$@"; do
    command -v "$b" >/dev/null 2>&1 || die "Required binary not found: $b"
  done
}

require_file() {
  local f
  for f in "$@"; do
    [[ -f "$f" ]] || die "Required file missing: $f"
  done
}

require_dir() {
  local d
  for d in "$@"; do
    [[ -d "$d" ]] || die "Required directory missing: $d"
  done
}

# Retry a command with exponential backoff
# Usage: retry 5 2 kubectl get ns
retry() {
  local max="${1:?max attempts}"; shift
  local sleep_s="${1:?sleep seconds}"; shift
  local attempt=1
  local delay="$sleep_s"
  until "$@"; do
    if (( attempt >= max )); then
      log_error "Command failed after ${max} attempts: $*"
      return 1
    fi
    log_warn "Attempt ${attempt}/${max} failed; retrying in ${delay}s: $*"
    sleep "$delay"
    attempt=$((attempt + 1))
    delay=$((delay * 2))
    (( delay > 60 )) && delay=60
  done
}

confirm_kube() {
  require_bin kubectl
  kubectl cluster-info >/dev/null 2>&1 || die "kubectl cannot reach cluster — check KUBECONFIG/context"
  log_info "Kubernetes context: $(kubectl config current-context 2>/dev/null || echo unknown)"
}

ensure_ns() {
  local ns="${1:?namespace}"
  if kubectl get ns "$ns" >/dev/null 2>&1; then
    log_info "Namespace exists: $ns"
  else
    log_info "Creating namespace: $ns"
    kubectl create namespace "$ns"
  fi
}

# Idempotent helm upgrade --install with retries
helm_upgrade_install() {
  local release="${1:?release}"; shift
  local chart="${1:?chart}"; shift
  local namespace="${1:?namespace}"; shift
  # remaining args passed to helm
  require_bin helm
  ensure_ns "$namespace"
  log_info "Helm upgrade --install ${release} (${chart}) in ${namespace}"
  retry 3 5 helm upgrade --install "$release" "$chart" \
    --namespace "$namespace" \
    --create-namespace \
    --wait --timeout 30m \
    "$@"
}

wait_deploy() {
  local ns="${1:?ns}"
  local name="${2:?deploy}"
  local timeout="${3:-600s}"
  log_info "Waiting for deploy/${name} in ${ns}"
  kubectl -n "$ns" rollout status "deploy/${name}" --timeout="$timeout"
}

ts() { date -u +"%Y-%m-%dT%H:%M:%SZ"; }

acquire_lock() {
  local lockfile="${1:?lockfile}"
  exec 9>"$lockfile"
  if ! flock -n 9; then
    die "Another instance holds lock: $lockfile"
  fi
}
