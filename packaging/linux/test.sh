#!/usr/bin/env bash
set -euo pipefail
arch=$1
out=$(realpath "$2/dist")
deb=$(dpkg --print-architecture)
temp=$(mktemp -d)
trap 'rm -r -- "$temp"' EXIT
cd "$temp"
tar -xzf "$out/XtalRefine-GPU-1.0.3-linux-$arch.tar.gz"
pkg=$PWD/XtalRefine-GPU-1.0.3-linux-$arch
dpkg-deb -x "$out/xtalrefine-portable_1.0.3-1_${deb}.deb" deb
deb/usr/bin/xtalrefine-hardware
export CUDA_VISIBLE_DEVICES=""
if "$pkg/install.sh" "$temp/installed" > install.log 2>&1; then exit 1; fi
test ! -e "$temp/installed"
grep -Ei "NVIDIA|CUDA|GPU" install.log
for exe in "$pkg/xtr" "$temp/deb/usr/bin/xtalrefine"; do
  "$exe" --verify-package
  "$exe" --version | grep -Fx 'XtalRefine 1.0.3'
  "$exe" --list-targets | tee targets
  grep -q 'sm_120' targets
  if [[ $arch == arm64 ]]; then grep -q 'sm_87.*sm_121' targets; fi
  if "$exe" --doctor > doctor.log 2>&1; then exit 1; fi
  cat doctor.log
  if "$exe" "$pkg/examples/twin" --backend cpu > cpu.log 2>&1; then exit 1; fi
  grep -F 'CPU refinement is disabled' cpu.log
  if "$exe" "$pkg/examples/twin" > auto.log 2>&1; then exit 1; fi
  grep -Ei 'NVIDIA|CUDA|GPU' auto.log
done
