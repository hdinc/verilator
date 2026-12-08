#!/usr/bin/env bash
# Runs INSIDE the manylinux2014 container (CentOS 7, glibc 2.17, devtoolset GCC).
# Invoked by ci/portable/build-portable.sh; not meant to be run on the host.
set -euo pipefail

VER="${TAG#v}"
PREFIX="/opt/verilator-$VER"          # compiled-in fallback root; wrapper script is relocatable anyway
STAGE="/tmp/stage"
NAME="verilator-$VER-linux-x86_64-glibc2.17"
JOBS="${BUILD_JOBS:-8}"
JEMALLOC_VER="5.3.0"  # fetch below pins its checksum

echo "=== toolchain"
# manylinux keeps CPython builds under /opt/python; put one on PATH as python3 (build-time only).
export PATH="$(ls -d /opt/python/cp3*/bin | sort -V | tail -1):$PATH"
# Build-only tools from upstream tarballs: CentOS 7 is EOL and its yum archive (vault.centos.org)
# throttles/403s, which made builds flaky.
# fetch OUT SHA256 URL...: try each URL in turn (mirrors go down; old curl does not retry
# refused/timed-out connections) and accept only the pinned checksum. IPv4 only: Docker has
# no IPv6 route and CentOS 7 curl does not fall back from an unreachable IPv6 address.
fetch() {
  local out="$1" sum="$2"; shift 2
  local url
  for url in "$@"; do
    if curl -4 -fsSL --retry 3 --connect-timeout 30 --max-time 600 -o "$out" "$url" \
        && echo "$sum  $out" | sha256sum -c --quiet -; then
      return 0
    fi
    echo "download failed or checksum mismatch: $url" >&2
  done
  return 1
}
GNU_MIRRORS="https://mirrors.kernel.org/gnu https://ftp.gnu.org/gnu https://ftpmirror.gnu.org/gnu"
build_tool() {  # archive, sha256, urls (space-separated), extra configure args...
  local archive="$1" sum="$2" urls="$3"; shift 3
  local d; d="$(mktemp -d)"
  # shellcheck disable=SC2086
  fetch "$d/$archive" "$sum" $urls
  tar -C "$d" -xf "$d/$archive" --strip-components=1
  (cd "$d" && ./configure -q --prefix=/usr/local "$@" && make -s -j"$JOBS" && make -s install) >/dev/null
  rm -rf "$d"
}
build_tool bison-3.8.2.tar.xz 9bba0214ccf7f1079c5d59210045227bcf619519840ebfa80cd3849cff5a5bf2 \
  "$(for m in $GNU_MIRRORS; do printf '%s ' "$m/bison/bison-3.8.2.tar.xz"; done)" --disable-nls
build_tool flex-2.6.4.tar.gz e87aae032bf07c26f85ac0ed3250998c37621d95f8bd748b31f15b33c45ee995 \
  https://github.com/westes/flex/releases/download/v2.6.4/flex-2.6.4.tar.gz --disable-nls
build_tool help2man-1.49.3.tar.xz 4d7e4fdef2eca6afe07a2682151cea78781e0a4e8f9622142d9f70c083a2fd4f \
  "$(for m in $GNU_MIRRORS; do printf '%s ' "$m/help2man/help2man-1.49.3.tar.xz"; done)" --disable-nls
hash -r
g++ --version | head -1; flex --version; bison --version | head -1; python3 --version; perl -v | sed -n 2p

echo "=== static jemalloc $JEMALLOC_VER"
cd /tmp
fetch jemalloc.tar.bz2 2db82d1e7119df3e71b7640219b6dfe84789bc0537983c3b7ac4f7189aecfeaa \
  "https://github.com/jemalloc/jemalloc/releases/download/$JEMALLOC_VER/jemalloc-$JEMALLOC_VER.tar.bz2"
tar xjf jemalloc.tar.bz2
cd "jemalloc-$JEMALLOC_VER"
./configure -q --prefix=/usr/local --disable-shared --enable-static --disable-cxx --disable-doc
make -j"$JOBS" -s build_lib_static
make -s install_lib_static install_include
rm -f /usr/local/lib/libjemalloc*.so*

echo "=== verilator $VER"
mkdir -p /tmp/vsrc
git -c safe.directory=/src -C /src archive "$SOURCE_COMMIT" | tar -C /tmp/vsrc -xf -
cd /tmp/vsrc
autoconf
# Store tool NAMES (not devtoolset paths) in include/verilated.mk so the server uses its own tools.
./configure --prefix="$PREFIX" CXX=g++ CC=gcc PYTHON3=python3 PERL=perl \
  CPPFLAGS="-I/usr/local/include" LDFLAGS="-L/usr/local/lib -Wl,--as-needed" LIBS="-ldl" \
  --enable-jemalloc --disable-tcmalloc
# Portable releases ship optimized binaries only; avoid compiling unused debug builds.
make -C src -j"$JOBS" opt
make DESTDIR="$STAGE" VL_INST_PUBLIC_BIN_FILES="verilator_bin verilator_coverage_bin" install-all

echo "=== slim"
strip --strip-debug "$STAGE$PREFIX"/bin/verilator_bin "$STAGE$PREFIX"/bin/verilator_coverage_bin
# configure found -latomic here, but RHEL/Alma 9 ship libatomic as a separate package not pulled in by
# gcc-c++, so linking models would fail there. x86_64 GCC inlines the atomics Verilator uses: drop it.
sed -i 's/ -latomic\b//' "$STAGE$PREFIX/share/verilator/include/verilated.mk"
grep -n '^CFG_LDLIBS_THREADS' "$STAGE$PREFIX/share/verilator/include/verilated.mk"

echo "=== checks"
# share/verilator/bin/verilator_bin is a perl redirect stub; the ELF lives in bin/
BIN="$STAGE$PREFIX/bin/verilator_bin"
grep -E 'jemalloc|tcmalloc|partial' config.log | grep -E '^(configure:.*(result|checking))' | tail -6 || true
grep -E '^CFG_LIBS_MALLOC|^CFG_LDFLAGS_SRC' src/Makefile_obj || true
file "$BIN"
ldd "$BIN"
nm -C "$BIN" | grep -c ' je_' | sed 's/^/jemalloc symbols linked: /'
echo "max GLIBC symbol version:"
MAX_GLIBC="$(objdump -T "$BIN" | grep -o 'GLIBC_[0-9.]*' | sort -uV | tail -1)"
echo "$MAX_GLIBC"
test "$(printf '%s\n' GLIBC_2.17 "$MAX_GLIBC" | sort -V | tail -1)" = GLIBC_2.17
grep -E '^(CXX|LINK|PERL|PYTHON3|CFG_CXXFLAGS_STD|CFG_CXXFLAGS_STD_NEWEST|CFG_CXXFLAGS_COROUTINES|CFG_CXX_VERSION) ' \
  "$STAGE$PREFIX/share/verilator/include/verilated.mk"
"$STAGE$PREFIX/bin/verilator" --version

echo "=== package"
printf 'source_commit=%s\nsource_version=%s\n' "$SOURCE_COMMIT" "$VERILATOR_SRC_VERSION" \
  > "$STAGE$PREFIX/BUILD_INFO"
mv "$STAGE$PREFIX" "/tmp/$NAME"
tar -C /tmp -czf "/out/$NAME.tar.gz" "$NAME"
chown "$HOST_UID:$HOST_GID" "/out/$NAME.tar.gz"
ls -l "/out/$NAME.tar.gz"
