#!/usr/bin/env bash
# -----------------------------------------------------------------------------
# upgrade.sh — helm-based component upgrade with pre-checks
# -----------------------------------------------------------------------------

set -euo pipefail
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=../lib/common.sh
source "${SCRIPT_DIR}/../lib/common.sh"

COMPONENT=""
CHART=""
VALUES=""
NS=""
RELEASE=""

while [[ $# -gt 0 ]]; do
  case "$1" in
    --component) COMPONENT="$2"; shift 2 ;;
    --chart) CHART="$2"; shift 2 ;;
    --values) VALUES="$2"; shift 2 ;;
    *) die "Unknown arg: $1" ;;
  esac
done

[[ -n "$COMPONENT" ]] || die "--component required"
confirm_kube

case "$COMPONENT" in
  harbor) NS=harbor; RELEASE=harbor; VALUES="${VALUES:-$PLATFORM_ROOT/helm/values/harbor-prod.yaml}" ;;
  gitlab) NS=gitlab; RELEASE=gitlab; VALUES="${VALUES:-$PLATFORM_ROOT/helm/values/gitlab-prod.yaml}" ;;
  argocd) NS=argocd; RELEASE=argocd; VALUES="${VALUES:-$PLATFORM_ROOT/helm/values/argocd-prod.yaml}" ;;
  runner) NS=gitlab-runner; RELEASE=gitlab-runner; VALUES="${VALUES:-$PLATFORM_ROOT/helm/values/gitlab-runner-prod.yaml}" ;;
  *) die "Unknown component $COMPONENT" ;;
esac

[[ -n "$CHART" ]] || die "--chart <offline.tgz|corp/name> required"
require_file "$VALUES"

log_info "Recording pre-upgrade revision"
helm -n "$NS" history "$RELEASE" | tail -n 5 || true
"${PLATFORM_ROOT}/scripts/backup/backup.sh" --component "$COMPONENT" || log_warn "Backup warning"

helm_upgrade_install "$RELEASE" "$CHART" "$NS" -f "$VALUES"
log_info "Upgrade complete for ${COMPONENT}"
