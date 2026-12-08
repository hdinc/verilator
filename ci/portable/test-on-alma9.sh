#!/usr/bin/env bash
# Smoke-test a portable tar.gz on a clean AlmaLinux 9.
# Usage: ci/portable/test-on-alma9.sh ci/portable/out/verilator-*.tar.gz
set -euo pipefail
PACKAGE="$(realpath "$1")"
HERE="$(cd "$(dirname "$0")" && pwd)"
PACKAGE_TMP="$(mktemp -d)"
trap 'rm -rf "$PACKAGE_TMP"' EXIT
case "$PACKAGE" in
  *.tar.gz) tar -C "$PACKAGE_TMP" -xzf "$PACKAGE" ;;
  *) echo "Expected a .tar.gz package" >&2; exit 1 ;;
esac

docker run --rm -v "$PACKAGE_TMP:/opt:ro" -v "$HERE/test:/test:ro" almalinux:9 bash -euc '
  V=$(ls -d /opt/verilator-*)/bin/verilator

  echo "=== 1. bare image: verilator_bin alone (no packages installed)"
  ldd $(dirname $V)/verilator_bin
  $(dirname $V)/verilator_bin --version

  echo "=== 2. install runtime deps"
  dnf -y -q install perl-interpreter perl-FindBin python3 make gcc-c++ zlib-devel lz4-devel >/dev/null
  $V --version

  echo "=== 3. build + run model (--binary --timing --trace-fst -j)"
  cp -r /test /w && cd /w
  $V --binary --timing --trace-fst -j 0 --top-module tb tb.sv
  ./obj_dir/Vtb
  ls -l dump.fst

  echo "=== 4. nested assertions: disabled accepted, enabled unsupported"
  $V --lint-only --no-assert --no-timing assertions-disabled.sv
  if $V --lint-only --assert --no-timing assertions-disabled.sv > enabled.log 2>&1; then
    echo "Expected enabled nested strength to be unsupported" >&2
    exit 1
  fi
  cat enabled.log
  grep -q "Unsupported: strong in a nested property expression" enabled.log
  if grep -q "syntax error" enabled.log; then exit 1; fi
'
