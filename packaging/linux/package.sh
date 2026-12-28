#!/usr/bin/env bash
# Run from the repository root with a fresh build directory.
set -euo pipefail
arch=$1
work=$(realpath "$2")
out="$work/dist"
mkdir -p "$out"
args=()
case "$arch" in
  x64) deb=amd64; args=(--os linux); sum=58b27e22c96b75368c8ab69eae337db0001dd0b8dda9c89f08920b0026f6b28b ;;
  arm64) deb=arm64; sum=bfc6ab8a567c75c1c93485fc08deafb843cfad568d08c9575f08ad921b4f7ebe ;;
  *) exit 2 ;;
esac
# Reuse only the pinned standalone .NET runtime from Portable 3.1.
base=XtalRefine-portable-3.1-linux-$arch
tarball="$work/$base.tar.gz"
if [[ ! -f $tarball ]]; then
  curl -fsSL --retry 3 "https://github.com/honghaocao838/XtalRefine/releases/download/portable-3.1/$base.tar.gz" -o "$tarball"
fi
echo "$sum  $tarball" | sha256sum -c -
tar -xzf "$tarball" -C "$work" --wildcards "$base/.dotnet/*"
python3 "$work/platform/pack.py" "${args[@]}" --runtime "$work/$base/.dotnet" --out "$out"
file="$out/XtalRefine-GPU-1.0.3-linux-$arch.tar.gz"
python3 packaging/linux/debian/build.py "$out" --out "$out" --arch "$deb" --sha256 "$(sha256sum "$file" | cut -d' ' -f1)"
