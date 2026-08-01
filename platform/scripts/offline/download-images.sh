#!/usr/bin/env bash
# -----------------------------------------------------------------------------
# download-images.sh
# Purpose: Pull container images listed in image-list.txt on a CONNECTED bastion.
# Air-gap note: Run only where Internet (or upstream mirrors) are reachable.
# -----------------------------------------------------------------------------

set -euo pipefail
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=../lib/common.sh
source "${SCRIPT_DIR}/../lib/common.sh"

LIST="${PLATFORM_ROOT}/images/image-list.txt"
OUT="/data/offline/images"
RUNTIME="docker" # docker|nerdctl|ctr

usage() {
  cat <<EOF
Usage: $0 [--list FILE] [--out DIR] [--runtime docker|nerdctl|ctr]
EOF
}

while [[ $# -gt 0 ]]; do
  case "$1" in
    --list) LIST="$2"; shift 2 ;;
    --out) OUT="$2"; shift 2 ;;
    --runtime) RUNTIME="$2"; shift 2 ;;
    -h|--help) usage; exit 0 ;;
    *) die "Unknown arg: $1" ;;
  esac
done

require_file "$LIST"
mkdir -p "$OUT"
DIGESTS="${OUT}/digests.txt"
: > "$DIGESTS"

pull_one() {
  local img="$1"
  case "$RUNTIME" in
    docker)
      require_bin docker
      retry 3 5 docker pull "$img"
      docker image inspect --format '{{index .RepoDigests 0}}' "$img" >> "$DIGESTS" || true
      ;;
    nerdctl)
      require_bin nerdctl
      retry 3 5 nerdctl pull "$img"
      ;;
    ctr)
      require_bin ctr
      retry 3 5 ctr -n k8s.io images pull "$img"
      ;;
    *) die "Unsupported runtime: $RUNTIME" ;;
  esac
}

log_info "Downloading images from ${LIST} using ${RUNTIME}"
while IFS= read -r line || [[ -n "$line" ]]; do
  # Skip comments/blank
  [[ -z "$line" || "$line" =~ ^[[:space:]]*# ]] && continue
  img="$(echo "$line" | awk '{$1=$1;print}')"
  log_info "Pulling ${img}"
  pull_one "$img"
done < "$LIST"

cp "$LIST" "${OUT}/image-list.txt"
log_info "Image download complete. Digests: ${DIGESTS}"
