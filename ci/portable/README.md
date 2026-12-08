# Portable Linux releases

Builds relocatable Verilator packages for Linux x86_64 with glibc 2.17 or newer
(static libstdc++ and jemalloc), so one tarball runs on any distribution since ~2014.

## Releases

Pushing a tag named `portable-*` runs `.github/workflows/portable-release.yml`. It builds
the tagged commit in manylinux2014 Docker, checks the GLIBC 2.17 ceiling, tests the package
on AlmaLinux 9, and publishes a GitHub Release with the tar.gz and its SHA256 file:

```bash
git tag -a portable-<version> -m 'Portable Verilator release'
git push origin refs/tags/portable-<version>
```

Other tags (such as upstream `v5.0NN` tags) do not publish. Push at most three tags at
once; GitHub creates no push events for larger batches. Releases are never replaced: use
a new tag for a new build. **Run workflow** in the Actions tab builds and validates any
branch without publishing; its package stays downloadable as an Actions artifact for 14 days.

## Install

```bash
sha256sum --ignore-missing -c verilator-*.sha256
tar -xzf verilator-*.tar.gz
export PATH="$PWD/$(basename verilator-*.tar.gz .tar.gz)/bin:$PATH"
verilator --version
```

Building models on AlmaLinux 9 needs:
`dnf install perl-interpreter perl-FindBin python3 make gcc-c++ zlib-devel lz4-devel`.
`BUILD_INFO` in the package records the compiler commit. Debug executables used by
`verilator --debug` are not included.

## Local build

Needs Docker and a clean working tree; packages `HEAD`:

```bash
BUILD_JOBS=8 ci/portable/build-portable.sh
ci/portable/test-on-alma9.sh ci/portable/out/*.tar.gz
```

- `build-portable.sh`: host entry; runs `container-build.sh` in manylinux2014.
- `container-build.sh`: builds bison/flex/help2man and static jemalloc, then an optimized
  Verilator from `git archive` of the commit; strips, checks GLIBC, packages.
- `test-on-alma9.sh`: bare binary startup, timing/FST simulation (`test/tb.sv`), and
  nested assertion parsing with `--no-assert` (`test/assertions-disabled.sv`).
