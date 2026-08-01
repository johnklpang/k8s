#!/usr/bin/env bash
# -----------------------------------------------------------------------------
# download-helm.sh
# Purpose: Download Helm binary tarball for offline installation
# -----------------------------------------------------------------------------

set -euo pipefail
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=../lib/common.sh
source "${SCRIPT_DIR}/../lib/common.sh"

VERSION="${HELM_VERSION:-v3.17.0}"
OUT="/data/offline/binaries"
ARCH="${HELM_ARCH:-linux-amd64}"

while [[ $# -gt 0 ]]; do
  case "$1" in
    --version) VERSION="$2"; shift 2 ;;
    --out) OUT="$2"; shift 2 ;;
    --arch) ARCH="$2"; shift 2 ;;
    *) die "Unknown arg: $1" ;;
  esac
done

mkdir -p "$OUT"
URL="https://get.helm.sh/helm-${VERSION}-${ARCH}.tar.gz"
DEST="${OUT}/helm-${VERSION}-${ARCH}.tar.gz"

log_info "Downloading Helm ${VERSION} from ${URL}"
require_bin curl
retry 3 5 curl -fsSL -o "$DEST" "$URL"
(cd "$OUT" && sha256sum "$(basename "$DEST")" > "helm-${VERSION}-${ARCH}.sha256")
log_info "Saved ${DEST}"
