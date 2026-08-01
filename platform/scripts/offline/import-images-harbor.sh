#!/usr/bin/env bash
# -----------------------------------------------------------------------------
# import-images-harbor.sh
# Purpose: Load tar images and push into Harbor inside the air-gap
# -----------------------------------------------------------------------------

set -euo pipefail
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=../lib/common.sh
source "${SCRIPT_DIR}/../lib/common.sh"

REGISTRY="registry.corp.local"
PROJECT="platform"
DIR="/data/offline/images"
USER_NAME=""
PASS_FILE=""

while [[ $# -gt 0 ]]; do
  case "$1" in
    --registry) REGISTRY="$2"; shift 2 ;;
    --project) PROJECT="$2"; shift 2 ;;
    --dir) DIR="$2"; shift 2 ;;
    --user) USER_NAME="$2"; shift 2 ;;
    --password-file) PASS_FILE="$2"; shift 2 ;;
    *) die "Unknown arg: $1" ;;
  esac
done

require_bin docker
require_dir "$DIR"
[[ -n "$USER_NAME" ]] || die "--user required"
require_file "$PASS_FILE"

PASS="$(tr -d '\n' < "$PASS_FILE")"
log_info "Logging into ${REGISTRY}"
echo "$PASS" | docker login "$REGISTRY" -u "$USER_NAME" --password-stdin

MAP="${DIR}/retag-map.txt"
: > "$MAP"

for tar in "$DIR"/*.tar; do
  [[ -f "$tar" ]] || continue
  log_info "Loading ${tar}"
  # Capture loaded image references
  loaded="$(docker load -i "$tar" | awk '/Loaded image:/{print $3} /Loaded image ID:/{print $4}')"
  if [[ -z "$loaded" ]]; then
    log_warn "Could not determine loaded image for ${tar}; skipping retag"
    continue
  fi
  while IFS= read -r src; do
    [[ -z "$src" ]] && continue
    # If image ID only, skip (need tagged images in export)
    if [[ "$src" =~ ^sha256: ]]; then
      log_warn "Image loaded by ID only (${src}); re-export with tags"
      continue
    fi
    # Strip registry host if present; keep path
    path="$src"
    if [[ "$src" == */*/* ]] || [[ "$src" == *.*/* ]]; then
      # registry/foo/bar:tag -> foo/bar:tag (best-effort)
      path="${src#*/}"
    fi
    dest="${REGISTRY}/${PROJECT}/${path}"
    # Flatten unexpected multi-slash by keeping last two components when needed
    log_info "Retag ${src} -> ${dest}"
    docker tag "$src" "$dest"
    retry 3 5 docker push "$dest"
    echo "${src} ${dest}" >> "$MAP"
  done <<< "$loaded"
done

log_info "Import complete. Mapping written to ${MAP}"
