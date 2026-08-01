#!/usr/bin/env bash
# -----------------------------------------------------------------------------
# download-charts.sh
# Purpose: helm pull all charts from chart-list.txt on a connected bastion
# -----------------------------------------------------------------------------

set -euo pipefail
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=../lib/common.sh
source "${SCRIPT_DIR}/../lib/common.sh"

LIST="${PLATFORM_ROOT}/helm/charts/chart-list.txt"
OUT="${PLATFORM_ROOT}/helm/charts/offline"
HELM_REPO_CACHE="${OUT}/.helm-cache"

while [[ $# -gt 0 ]]; do
  case "$1" in
    --list) LIST="$2"; shift 2 ;;
    --out) OUT="$2"; shift 2 ;;
    *) die "Unknown arg: $1" ;;
  esac
done

require_bin helm
require_file "$LIST"
mkdir -p "$OUT" "$HELM_REPO_CACHE"
export HELM_CACHE_HOME="$HELM_REPO_CACHE"
export HELM_CONFIG_HOME="$HELM_REPO_CACHE"
export HELM_DATA_HOME="$HELM_REPO_CACHE"

declare -A ADDED=()

log_info "Downloading Helm charts into ${OUT}"
while IFS= read -r line || [[ -n "$line" ]]; do
  [[ -z "$line" || "$line" =~ ^[[:space:]]*# ]] && continue
  IFS='|' read -r repo_name repo_url chart version <<< "$line"
  [[ -n "$repo_name" && -n "$repo_url" && -n "$chart" && -n "$version" ]] || die "Bad line: $line"

  if [[ -z "${ADDED[$repo_name]:-}" ]]; then
    log_info "Adding helm repo ${repo_name} -> ${repo_url}"
    helm repo add "$repo_name" "$repo_url" --force-update
    ADDED[$repo_name]=1
  fi
done < "$LIST"

helm repo update

while IFS= read -r line || [[ -n "$line" ]]; do
  [[ -z "$line" || "$line" =~ ^[[:space:]]*# ]] && continue
  IFS='|' read -r repo_name repo_url chart version <<< "$line"
  log_info "Pulling ${repo_name}/${chart}:${version}"
  retry 3 5 helm pull "${repo_name}/${chart}" --version "$version" -d "$OUT"
done < "$LIST"

(cd "$OUT" && sha256sum ./*.tgz > sha256sums.txt)
log_info "Charts downloaded. Checksums at ${OUT}/sha256sums.txt"
