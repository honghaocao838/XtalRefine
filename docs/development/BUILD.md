# GPU 1.0.3 build

The Windows installer uses the 1.0.3 GPU engine. From the repository root on Linux x86-64, use the [Portable build prerequisites](../../src/platform/README.md) with CUDA 12.9 NVRTC for all 11 targets. Preparation applies four GPU files over the shared x64 tree. Kernel source is in the assembled `src/kernels.cu`. The [probe and launcher](../../packaging/windows/native) use Zig 0.13.0.

```sh
python3 packaging/windows/prepare.py out/gpu
(cd out/gpu && bash linux/build.sh /path/to/nvrtc/lib)
python3 integrations/olex2/tests/bridge_smoke.py
```

## Repackage the release

The small update reuses a byte range of the installed kernel images. The release-specific packaging step checks the exact rebuilt DLL and takes the unchanged Windows runtime, launcher, probe and base payload from the published full installer. It does not execute the installer. Use Python 3.10+ and NSIS with Unicode plug-ins. Download Setup from the [release tag](https://github.com/honghaocao838/XtalRefine/tree/v1.0.3/downloads).

```sh
python3 packaging/windows/prepare.py out/gpu /path/to/XtalRefine-GPU-1.0.3-Setup-x64.exe /path/to/XtalRefine.dll
cd out/gpu/installer
makensis -DPATCH src/setup.nsi
makensis src/setup.nsi
```

Different toolchains or CUDA images can change the DLL hash. For a changed engine, regenerate the manifest, binary ranges and checks in rebuild.ps1, gpu.ps1 and bridge/manage.ps1 before shipping updates.

## Linux GPU 1.0.3

On native Linux x64 or ARM64 with the .NET 8.0.428 SDK, dpkg, Python 3 and curl, run these commands from the repository root. Set arch to arm64 on aarch64.

```sh
arch=x64
bash packaging/linux/build.sh "$arch" out
bash packaging/linux/test.sh "$arch" out
```

The build pins the Portable 3.1 archive by SHA-256, reuses its .NET runtime and reads its CUDA images without executing the old assembly. It checks the kernel source and validates each image. The GPU-only assembly is rebuilt from the GPU sources with the appropriate platform loader. Output goes to out/dist. The tests hide GPUs to check the error path. For a live device check use --doctor.

To compile all CUDA images from scratch, use a fresh directory, matching CUDA 12.9 NVRTC and builtins, then run the packaging step.

```sh
python3 packaging/linux/prepare.py "$arch" fresh
bash fresh/linux/build.sh /path/to/nvrtc/lib
bash packaging/linux/package.sh "$arch" fresh
```
