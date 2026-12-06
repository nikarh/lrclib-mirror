#!/usr/bin/env bash
# Checks the release archives scripts/package.sh built for an architecture without running them, so that it works for
# one the machine can't run: each holds the binary (0755), the license files and the README, and nothing else; each
# binary is for that architecture; the glibc one asks for the loader at the path the images and distributions have
# it, needs only the libraries the image carries (Dockerfile.ci) and no glibc newer than 2.28; the musl one is static
# and has mimalloc in it. Both carry their dependency list (cargo-auditable's .dep-v0 section).
#
#   scripts/check-binaries.sh <x86_64|aarch64> [directory, default out]
set -euo pipefail
arch=$1 dir=${2:-out}
case "${arch}" in
  x86_64) machine='Advanced Micro Devices X86-64' loader=/lib64/ld-linux-x86-64.so.2 ;;
  aarch64) machine=AArch64 loader=/lib/ld-linux-aarch64.so.1 ;;
  *) echo "unknown architecture: ${arch}" >&2 && exit 2 ;;
esac
# What Dockerfile.ci copies: a binary linked against glibc 2.28 still has libpthread and libdl apart from libc.
libraries=(libc.so.6 libm.so.6 libpthread.so.0 libdl.so.2)
glibc=2.28
export LC_ALL=C

fail() {
  echo "$1: $2" >&2
  exit 1
}
check_machine() {
  [[ $(readelf -hW "$1" | sed -n 's/^ *Machine: *//p') == "${machine}" ]] || fail "$1" "not an ${arch} binary"
}
interpreter() { readelf -lW "$1" | sed -n 's/.*Requesting program interpreter: \(.*\)]$/\1/p'; }
needed() { readelf -dW "$1" | sed -n 's/.*(NEEDED).*\[\(.*\)\]$/\1/p'; }
check_dependencies() { readelf -SW "$1" | grep -q ' \.dep-v0 ' || fail "$1" "has no dependency list"; }

work=$(mktemp -d)
trap 'rm -rf "${work}"' EXIT
expected=$(printf '%s\n' lrclib-mirror LICENSE-APACHE LICENSE-MIT README.md LICENSE-lrclib LICENSE-lrclib-homepage \
  | sort)
# Unpacks lrclib-mirror-<arch>-linux-<libc>.tar.gz, checks what it holds and prints the path of the binary.
unpack() { # <libc>
  local archive=${dir}/lrclib-mirror-${arch}-linux-$1.tar.gz to=${work}/$1
  mkdir -p "${to}"
  tar -xzf "${archive}" -C "${to}"
  [[ $(tar -tzf "${archive}" | sort) == "${expected}" ]] \
    || fail "${archive}" "doesn't hold exactly ${expected//$'\n'/ }"
  [[ $(stat -c %a "${to}/lrclib-mirror") == 755 ]] || fail "${archive}" "lrclib-mirror isn't mode 0755"
  echo "${to}/lrclib-mirror"
}

gnu=$(unpack gnu)
check_machine "${gnu}"
check_dependencies "${gnu}"
[[ $(interpreter "${gnu}") == "${loader}" ]] || fail "${gnu}" "its loader isn't ${loader}"
mapfile -t libs < <(needed "${gnu}")
printf '%s\n' "${libs[@]}" | grep -qxF libc.so.6 || fail "${gnu}" "not linked against glibc"
for lib in "${libs[@]}"; do
  # On aarch64 the loader itself is one (it has __stack_chk_guard): it is loaded already, under that name.
  [[ ${lib} == "${loader##*/}" ]] && continue
  printf '%s\n' "${libraries[@]}" | grep -qxF "${lib}" || fail "${gnu}" "needs ${lib}, which the image lacks"
done
newest=$(readelf -VW "${gnu}" | grep -o 'GLIBC_[0-9.]*' | sed 's/GLIBC_//' | sort -uV | tail -n 1)
[[ $(printf '%s\n' "${newest}" "${glibc}" | sort -V | tail -n 1) == "${glibc}" ]] \
  || fail "${gnu}" "needs glibc ${newest}, newer than ${glibc}"
echo "lrclib-mirror-${arch}-linux-gnu: ${arch}, ${loader}, ${libs[*]}, glibc ${newest}"

musl=$(unpack musl)
check_machine "${musl}"
check_dependencies "${musl}"
[[ -z $(interpreter "${musl}") && -z $(needed "${musl}") ]] || fail "${musl}" "not static"
# Its symbols may be stripped; mimalloc's messages show it is linked in.
grep -qaF 'mimalloc: warning' "${musl}" || fail "${musl}" "mimalloc isn't linked in"
echo "lrclib-mirror-${arch}-linux-musl: ${arch}, static, with mimalloc"
