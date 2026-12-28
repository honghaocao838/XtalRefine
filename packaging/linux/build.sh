#!/usr/bin/env bash
# Build the managed engine from source. Reuse matching CUDA resources and host runtime.
set -euo pipefail
arch=$1
work=$(realpath "$2")
python3 packaging/linux/prepare.py "$arch" "$work"
base=XtalRefine-portable-3.1-linux-$arch
tarball="$work/$base.tar.gz"
case "$arch" in
  x64) expected="60 61 70 75 80 86 89 90 100 103 120"; checksum=58b27e22c96b75368c8ab69eae337db0001dd0b8dda9c89f08920b0026f6b28b ;;
  arm64) expected="60 61 70 75 80 86 87 89 90 100 103 120 121"; checksum=bfc6ab8a567c75c1c93485fc08deafb843cfad568d08c9575f08ad921b4f7ebe ;;
  *) exit 2 ;;
esac
if [[ -n ${XTR_ARCHIVES:-} ]]; then
  cp "$XTR_ARCHIVES/$base.tar.gz" "$tarball"
else
  curl -fsSL --retry 3 "https://github.com/honghaocao838/XtalRefine/releases/download/portable-3.1/$base.tar.gz" -o "$tarball"
fi
echo "$checksum  $tarball" | sha256sum -c -
tar -xzf "$tarball" -C "$work" "$base/app/XtalRefine.dll"
mkdir "$work/images"
cp -r packaging/linux/images "$work/reader"
dotnet run --project "$work/reader" -- "$work/$base/app/XtalRefine.dll" "$work/src/kernels.cu" "$work/images"
for sm in $expected; do
  python3 "$work/linux/check_cubin.py" "$work/images/sm_$sm.cubin" "$sm"
done
test "$(find "$work/images" -name '*.cubin' | wc -l)" -eq "$(wc -w <<< "$expected")"
dotnet build "$work/linux/XtalRefine.csproj" -c Release -p:XtrKernelDir="$work/images"
bash packaging/linux/package.sh "$arch" "$work"
