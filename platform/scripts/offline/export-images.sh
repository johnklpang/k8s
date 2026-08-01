#!/usr/bin/env bash
# -----------------------------------------------------------------------------
# export-images.sh
# Purpose: docker/nerdctl save images to tar + sha256sums for sneakernet transfer
# -----------------------------------------------------------------------------

set -euo pipefail
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=../lib/common.sh
source "${SCRIPT_DIR}/../lib/common.sh"

LIST="${PLATFORM_ROOT}/images/image-list.txt"
OUT="/data/offline/images"
RUNTIME="docker"

while [[ $# -gt 0 ]]; do
  case "$1" in
    --list) LIST="$2"; shift 2 ;;
    --out) OUT="$2"; shift 2 ;;
    --runtime) RUNTIME="$2"; shift 2 ;;
    *) die "Unknown arg: $1" ;;
  esac
done

require_file "$LIST"
mkdir -p "$OUT"
SUMS="${OUT}/sha256sums.txt"
: > "$SUMS"

safe_name() {
  # registry/path/name:tag -> registry_path_name_tag.tar
  echo "$1" | sed 's#[/:]#_#g'
}

log_info "Exporting images to ${OUT}"
while IFS= read -r line || [[ -n "$line" ]]; do
  [[ -z "$line" || "$line" =~ ^[[:space:]]*# ]] && continue
  img="$(echo "$line" | awk '{$1=$1;print}')"
  tar_name="$(safe_name "$img").tar"
  tar_path="${OUT}/${tar_name}"
  log_info "Saving ${img} -> ${tar_path}"
  case "$RUNTIME" in
    docker)
      require_bin docker
      docker save -o "$tar_path" "$img"
      ;;
    nerdctl)
      require_bin nerdctl
      nerdctl save -o "$tar_path" "$img"
      ;;
    ctr)
      require_bin ctr
      ctr -n k8s.io images export "$tar_path" "$img"
      ;;
    *) die "Unsupported runtime: $RUNTIME" ;;
  esac
  (cd "$OUT" && sha256sum "$tar_name" >> "$SUMS")
done < "$LIST"

log_info "Export complete. Checksums: ${SUMS}"
