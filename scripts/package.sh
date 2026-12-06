#!/usr/bin/env bash
# Release builds of the binary (with the web search embedded), twice, each packed with its license files and the
# README in a flat archive in out/: linked against glibc (2.28 or later: RHEL/Alma/Rocky 8, Debian 10, Ubuntu 18.10)
# for the default image, which carries glibc's loader and libraries, and static (musl) for the -musl image. The musl
# build has mimalloc in place of musl's allocator, which is slow and keeps the memory the server frees. Each binary
# carries the list of crates it was built from (cargo-auditable's .dep-v0 section), which `cargo audit bin`, Syft,
# Trivy and Grype read; next to each archive is its SBOM, <archive>.spdx.json, Syft's reading of it.
#
#   scripts/package.sh [x86_64|aarch64]
#
# Needs zig, cargo-zigbuild, cargo-auditable and syft (mise run package installs them), jq and a built web search
# (web/dist).
set -euo pipefail
arch=${1:-x86_64}
case "${arch}" in
  x86_64 | aarch64) ;;
  *) echo "unknown architecture: ${arch}" >&2 && exit 2 ;;
esac
cd "$(dirname "$0")/.."
[[ -f web/dist/index.html ]] || { echo "web/dist is missing: mise run web:build" >&2; exit 1; }
glibc=2.28
musl=${arch}-unknown-linux-musl
gnu=${arch}-unknown-linux-gnu
rustup target add "${musl}" "${gnu}" >/dev/null
# cargo auditable runs `cargo zigbuild` with itself as rustc's wrapper for this workspace's crates, which embeds the
# dependency list in the binary.
cargo auditable zigbuild --locked --release --target "${musl}" -p lrclib-mirror
# The suffix sets the oldest glibc the binary runs with.
cargo auditable zigbuild --locked --release --target "${gnu}.${glibc}" -p lrclib-mirror
binary_gnu=target/${gnu}/release/lrclib-mirror
binary_musl=target/${musl}/release/lrclib-mirror

version=$(cargo pkgid -p lrclib-mirror | sed 's/.*[#@]//')${LRCLIB_MIRROR_VERSION_SUFFIX:-}
if [[ "${arch}" == "$(uname -m)" ]]; then
  for binary in "${binary_gnu}" "${binary_musl}"; do
    reported=$("${binary}" --version | awk '{print $2}')
    [[ "${reported}" == "${version}" ]] || { echo "${binary} is ${reported}, expected ${version}" >&2; exit 1; }
  done
fi
mkdir -p out
for libc in gnu musl; do
  binary=binary_${libc}
  stage=target/package/${arch}-linux-${libc}
  rm -rf "${stage}"
  mkdir -p "${stage}"
  install -m 0755 "${!binary}" "${stage}/lrclib-mirror"
  # The MIT notices of LRCLIB's server (ported to this crate) and web search (reimplemented in web/) go along.
  install -m 0644 LICENSE-MIT LICENSE-APACHE README.md licenses/LICENSE-lrclib licenses/LICENSE-lrclib-homepage \
    "${stage}/"
  # Flat: the names as they are (lrclib-mirror, not ./lrclib-mirror), so `tar xz lrclib-mirror` finds it.
  (cd "${stage}" && tar --owner=0 --group=0 --numeric-owner --sort=name -cf - -- *) \
    | gzip -n > "out/lrclib-mirror-${arch}-linux-${libc}.tar.gz"
  sbom=out/lrclib-mirror-${arch}-linux-${libc}.tar.gz.spdx.json
  SYFT_CHECK_FOR_APP_UPDATE=false syft scan -q "out/lrclib-mirror-${arch}-linux-${libc}.tar.gz" -o "spdx-json=${sbom}"
  jq -e '[.packages[] | select(.name == "lrclib-mirror")] | length == 1' "${sbom}" > /dev/null \
    || { echo "${sbom} doesn't list the lrclib-mirror crate" >&2; exit 1; }
done
echo "${version}:" out/lrclib-mirror-"${arch}"-linux-*
