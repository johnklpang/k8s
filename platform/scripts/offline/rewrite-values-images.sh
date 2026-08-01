#!/usr/bin/env bash
# -----------------------------------------------------------------------------
# rewrite-values-images.sh
# Purpose: Deterministically rewrite public registries to Harbor in values YAML
# -----------------------------------------------------------------------------

set -euo pipefail
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=../lib/common.sh
source "${SCRIPT_DIR}/../lib/common.sh"

REGISTRY="registry.corp.local"
TARGET_DIR="${PLATFORM_ROOT}/helm/values"
DRY_RUN=0

while [[ $# -gt 0 ]]; do
  case "$1" in
    --registry) REGISTRY="$2"; shift 2 ;;
    --dir) TARGET_DIR="$2"; shift 2 ;;
    --dry-run) DRY_RUN=1; shift ;;
    *) die "Unknown arg: $1" ;;
  esac
done

require_dir "$TARGET_DIR"

# Ordered replacements: longer/more specific first where needed
declare -a PAIRS=(
  "registry.k8s.io=${REGISTRY}/k8s"
  "quay.io/argoproj=${REGISTRY}/argoproj"
  "quay.io/cilium=${REGISTRY}/cilium"
  "quay.io/jetstack=${REGISTRY}/jetstack"
  "quay.io/metallb=${REGISTRY}/metallb"
  "quay.io/minio=${REGISTRY}/minio"
  "quay.io/prometheus-operator=${REGISTRY}/prometheus-operator"
  "quay.io/prometheus=${REGISTRY}/prometheus"
  "ghcr.io/dexidp=${REGISTRY}/dexidp"
  "ghcr.io/kyverno=${REGISTRY}/kyverno"
  "docker.io/library=${REGISTRY}/library"
  "docker.io/bitnami=${REGISTRY}/bitnami"
  "docker.io/goharbor=${REGISTRY}/goharbor"
  "goharbor/=${REGISTRY}/goharbor/"
  "grafana/=${REGISTRY}/grafana/"
  "fluent/=${REGISTRY}/fluent/"
  "velero/=${REGISTRY}/velero/"
  "gitlab/=${REGISTRY}/gitlab/"
  "opensearchproject/=${REGISTRY}/opensearchproject/"
  "aquasec/=${REGISTRY}/aquasec/"
  "falcosecurity/=${REGISTRY}/falcosecurity/"
  "gcr.io/kaniko-project=${REGISTRY}/kaniko-project"
)

log_info "Rewriting image registries under ${TARGET_DIR} -> ${REGISTRY}"
while IFS= read -r -d '' file; do
  tmp="${file}.tmp"
  cp "$file" "$tmp"
  for pair in "${PAIRS[@]}"; do
    src="${pair%%=*}"
    dst="${pair#*=}"
    sed -i "s#${src}#${dst}#g" "$tmp"
  done
  if [[ "$DRY_RUN" == "1" ]]; then
    if ! diff -q "$file" "$tmp" >/dev/null; then
      log_info "Would update: $file"
      diff -u "$file" "$tmp" || true
    fi
    rm -f "$tmp"
  else
    if ! diff -q "$file" "$tmp" >/dev/null; then
      mv "$tmp" "$file"
      log_info "Updated: $file"
    else
      rm -f "$tmp"
    fi
  fi
done < <(find "$TARGET_DIR" -type f \( -name '*.yaml' -o -name '*.yml' \) -print0)

log_info "Rewrite complete"
