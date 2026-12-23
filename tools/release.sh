#!/bin/sh
# Build the files of a release into a directory:
#
#   tools/release.sh DIR [VERSION]
#
# Makes a static binary that runs on any x86_64 Linux, with its checksum, the
# udev rule and the systemd unit. Without VERSION the binary keeps the `-dev`
# version of the source.
#
# Run `blood pkg fetch` once before. Needs `blood`, clang and Debian's
# musl-dev; if that is unpacked somewhere else than /, say where with
# BLOOD_MUSL_SYSROOT.
set -eu

[ $# -ge 1 ] || { echo "usage: tools/release.sh DIR [VERSION]" >&2; exit 2; }
mkdir -p "$1"
out="$(cd "$1" && pwd)"
version="${2:-}"
cd "$(dirname "$0")/.."

# The version goes into a copy, so the checkout stays as it is.
src="$(mktemp -d)"
trap 'rm -rf "$src"' EXIT
cp -R package.blood package.lock workspace.blood main.blood core daemon cli examples "$src"
if [ -n "$version" ]; then
    sed -i "s|^pub const VERSION: str = .*|pub const VERSION: str = \"$version\"|" "$src/daemon/serve.blood"
fi

asset=apexkb-x86_64-linux
(cd "$src" && BLOOD_CPU=generic BLOOD_MUSL_SYSROOT="${BLOOD_MUSL_SYSROOT:-/}" \
    blood build apexkb_blood.main -o "$out/$asset" --target x86_64-unknown-linux-musl)
cp packaging/70-apexkb.rules packaging/apexkb.service "$out"
(cd "$out" && sha256sum "$asset" > "$asset.sha256")

built="$("$out/$asset" --version)"
[ -z "$version" ] || [ "$built" = "apexkb $version" ] || { echo "built '$built', not $version" >&2; exit 1; }
echo "$built in $out"
