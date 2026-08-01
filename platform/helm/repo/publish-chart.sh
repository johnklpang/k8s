#!/usr/bin/env bash
# -----------------------------------------------------------------------------
# publish-chart.sh — package a chart and update internal Helm repo index
# -----------------------------------------------------------------------------

set -euo pipefail
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=../../scripts/lib/common.sh
source "${SCRIPT_DIR}/../../scripts/lib/common.sh"

CHART_DIR=""
REPO_DIR="/var/www/helm"
REPO_URL="https://helm.corp.local"

while [[ $# -gt 0 ]]; do
  case "$1" in
    --chart-dir) CHART_DIR="$2"; shift 2 ;;
    --repo-dir) REPO_DIR="$2"; shift 2 ;;
    --repo-url) REPO_URL="$2"; shift 2 ;;
    *) die "Unknown arg: $1" ;;
  esac
done

[[ -n "$CHART_DIR" ]] || die "--chart-dir required"
require_bin helm
require_dir "$CHART_DIR"
mkdir -p "$REPO_DIR"

log_info "Packaging ${CHART_DIR}"
helm package "$CHART_DIR" -d "$REPO_DIR"
helm repo index "$REPO_DIR" --url "$REPO_URL" --merge "${REPO_DIR}/index.yaml" 2>/dev/null \
  || helm repo index "$REPO_DIR" --url "$REPO_URL"
(cd "$REPO_DIR" && sha256sum ./*.tgz > sha256sums.txt)
log_info "Published charts in ${REPO_DIR}"
