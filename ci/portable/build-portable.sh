#!/usr/bin/env bash
# Build a portable Verilator (glibc >= 2.17, x86_64) from this repository's HEAD
# inside a manylinux2014 container. Requires Docker and a clean working tree.
# Usage: ci/portable/build-portable.sh [VERSION_LABEL]
# Output: ci/portable/out/verilator-<label>-linux-x86_64-glibc2.17.{tar.gz,sha256}
set -euo pipefail

HERE="$(cd "$(dirname "$0")" && pwd)"
REPO="$(git -C "$HERE" rev-parse --show-toplevel)"
OUT="$HERE/out"
IMAGE="quay.io/pypa/manylinux2014_x86_64"
JEMALLOC_VER="5.3.0"

if [ -n "$(git -C "$REPO" status --porcelain --untracked-files=normal)" ]; then
  echo "Commit source changes before building a release." >&2
  exit 1
fi
SOURCE_COMMIT="$(git -C "$REPO" rev-parse HEAD)"
SOURCE_VERSION="$(git -C "$REPO" describe --tags --always)"
TAG="${1:-$SOURCE_VERSION}"
case "$TAG" in
  *[!a-zA-Z0-9._+-]*) echo "Invalid version label: $TAG" >&2; exit 1 ;;
esac
mkdir -p "$OUT"

docker run --rm \
  -v "$REPO:/src:ro" \
  -v "$OUT:/out" \
  -v "$HERE/container-build.sh:/container-build.sh:ro" \
  -e TAG="$TAG" -e JEMALLOC_VER="$JEMALLOC_VER" \
  -e SOURCE_COMMIT="$SOURCE_COMMIT" -e VERILATOR_SRC_VERSION="$SOURCE_VERSION" \
  -e BUILD_JOBS="${BUILD_JOBS:-8}" \
  -e HOST_UID="$(id -u)" -e HOST_GID="$(id -g)" \
  "$IMAGE" bash /container-build.sh

NAME="verilator-${TAG#v}-linux-x86_64-glibc2.17"
(cd "$OUT" && sha256sum "$NAME.tar.gz" > "$NAME.sha256")
ls -lh "$OUT/$NAME.tar.gz" "$OUT/$NAME.sha256"
