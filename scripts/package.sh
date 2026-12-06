#!/usr/bin/env bash
# Release builds of the binary (with the web search embedded), twice: linked against glibc (2.31 or later:
# Debian 11, Ubuntu 20.04) for the default image, which carries glibc's loader and libraries, and static (musl) for
# the -musl image. The musl build has mimalloc in place of musl's allocator, which is slow and keeps the memory the
# server frees.
#
#   scripts/package.sh [x86_64|aarch64]
#
# Needs zig and cargo-zigbuild (mise run package installs them) and a built web search (web/dist).
set -euo pipefail
arch=${1:-x86_64}
case "${arch}" in
  x86_64 | aarch64) ;;
  *) echo "unknown architecture: ${arch}" >&2 && exit 2 ;;
esac
cd "$(dirname "$0")/.."
[[ -f web/dist/index.html ]] || { echo "web/dist is missing: mise run web:build" >&2; exit 1; }
glibc=2.31
musl=${arch}-unknown-linux-musl
gnu=${arch}-unknown-linux-gnu
rustup target add "${musl}" "${gnu}" >/dev/null
cargo zigbuild --locked --release --target "${musl}" -p lrclib-mirror
# The suffix sets the oldest glibc the binary runs with.
cargo zigbuild --locked --release --target "${gnu}.${glibc}" -p lrclib-mirror
binary_gnu=target/${gnu}/release/lrclib-mirror
binary_musl=target/${musl}/release/lrclib-mirror

version=$(cargo pkgid -p lrclib-mirror | sed 's/.*[#@]//')${LRCLIB_MIRROR_VERSION_SUFFIX:-}
if [[ "${arch}" == "$(uname -m)" ]]; then
  for binary in "${binary_gnu}" "${binary_musl}"; do
    reported=$("${binary}" --version | awk '{print $2}')
    [[ "${reported}" == "${version}" ]] || { echo "${binary} is ${reported}, expected ${version}" >&2; exit 1; }
  done
fi
echo "${binary_gnu}, ${binary_musl} (${version})"
