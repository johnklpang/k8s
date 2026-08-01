#!/usr/bin/env bash
# -----------------------------------------------------------------------------
# install-runner.sh — GitLab Runner (Kubernetes executor) Helm install
# Requires: secret gitlab-runner-secret with runner-token (or runner-registration-token)
# -----------------------------------------------------------------------------

set -euo pipefail
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=../lib/common.sh
source "${SCRIPT_DIR}/../lib/common.sh"

NS="gitlab-runner"
RELEASE="gitlab-runner"
VALUES="${PLATFORM_ROOT}/helm/values/gitlab-runner-prod.yaml"
CHART_REF="${PLATFORM_ROOT}/helm/charts/offline/gitlab-runner-0.71.0.tgz"
TOKEN_FILE=""

while [[ $# -gt 0 ]]; do
  case "$1" in
    --namespace) NS="$2"; shift 2 ;;
    --values) VALUES="$2"; shift 2 ;;
    --chart) CHART_REF="$2"; shift 2 ;;
    --token-file) TOKEN_FILE="$2"; shift 2 ;;
    *) die "Unknown arg: $1" ;;
  esac
done

confirm_kube
require_file "$VALUES"
[[ -f "$CHART_REF" ]] || CHART_REF="corp/gitlab-runner"
ensure_ns "$NS"

if [[ -n "$TOKEN_FILE" ]]; then
  require_file "$TOKEN_FILE"
  TOKEN="$(tr -d '\n' < "$TOKEN_FILE")"
  kubectl -n "$NS" create secret generic gitlab-runner-secret \
    --from-literal=runner-token="$TOKEN" \
    --dry-run=client -o yaml | kubectl apply -f -
fi

if ! kubectl -n "$NS" get secret gitlab-runner-secret >/dev/null 2>&1; then
  die "Missing secret ${NS}/gitlab-runner-secret — create it or pass --token-file"
fi

helm_upgrade_install "$RELEASE" "$CHART_REF" "$NS" -f "$VALUES"
log_info "GitLab Runner install complete"
kubectl -n "$NS" get pods
