#!/usr/bin/env bash
# -----------------------------------------------------------------------------
# create-registry-secret.sh
# Purpose: Create/update docker-registry pull secret and attach to a ServiceAccount
# -----------------------------------------------------------------------------

set -euo pipefail
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=../lib/common.sh
source "${SCRIPT_DIR}/../lib/common.sh"

NS="default"
REGISTRY="registry.corp.local"
SECRET_NAME="harbor-pull-secret"
SA="default"
USER_NAME="${HARBOR_USER:-}"
PASS="${HARBOR_PASSWORD:-}"
PASS_FILE=""

while [[ $# -gt 0 ]]; do
  case "$1" in
    --namespace|-n) NS="$2"; shift 2 ;;
    --registry) REGISTRY="$2"; shift 2 ;;
    --secret-name) SECRET_NAME="$2"; shift 2 ;;
    --sa) SA="$2"; shift 2 ;;
    --user) USER_NAME="$2"; shift 2 ;;
    --password-file) PASS_FILE="$2"; shift 2 ;;
    *) die "Unknown arg: $1" ;;
  esac
done

confirm_kube
ensure_ns "$NS"
[[ -n "$USER_NAME" ]] || die "HARBOR_USER or --user required"
if [[ -n "$PASS_FILE" ]]; then
  require_file "$PASS_FILE"
  PASS="$(tr -d '\n' < "$PASS_FILE")"
fi
[[ -n "$PASS" ]] || die "HARBOR_PASSWORD or --password-file required"

# Idempotent: delete + recreate secret (docker-registry type)
kubectl -n "$NS" delete secret "$SECRET_NAME" --ignore-not-found
kubectl -n "$NS" create secret docker-registry "$SECRET_NAME" \
  --docker-server="$REGISTRY" \
  --docker-username="$USER_NAME" \
  --docker-password="$PASS"

# Ensure SA exists
kubectl -n "$NS" get sa "$SA" >/dev/null 2>&1 || kubectl -n "$NS" create sa "$SA"

# Patch imagePullSecrets (merge-like via kubectl patch)
kubectl -n "$NS" patch sa "$SA" --type merge -p \
  "{\"imagePullSecrets\":[{\"name\":\"${SECRET_NAME}\"}]}"

log_info "Secret ${SECRET_NAME} attached to SA ${SA} in ${NS}"
