# GPU 3.3.2 build

The Windows installer uses the 3.3.1 GPU engine. From the repository root on Linux x86-64, use the [Portable build prerequisites](../source/README.md) with CUDA 12.9 NVRTC for all 11 targets. Preparation applies four GPU files over the shared x64 tree. Kernel source is in the assembled `src/kernels.cu`. The [probe and launcher](../packaging/windows/) use Zig 0.13.0.

```sh
python3 gpu/prepare.py out/gpu
(cd out/gpu && bash linux/build.sh /path/to/nvrtc/lib)
python3 gpu/windows/src/bridge/tests/bridge_smoke.py
```

## Repackage the release

The small update reuses a byte range of the installed kernel images. The release-specific packaging step checks the exact rebuilt DLL and takes the unchanged Windows runtime, launcher, probe and base payload from the published full installer. It does not execute the installer. Use Python 3.10+ and NSIS with Unicode plug-ins. Download Setup from the [release tag](https://github.com/honghaocao838/XtalRefine/tree/gpu-3.3.2/downloads).

```sh
python3 gpu/prepare.py out/gpu /path/to/XtalRefine-GPU-3.3.2-Setup-x64.exe /path/to/XtalRefine.dll
cd out/gpu/installer
makensis -DPATCH src/setup.nsi
makensis src/setup.nsi
```

Different toolchains or CUDA images can change the DLL hash. For a changed engine, regenerate the manifest, binary ranges and checks in rebuild.ps1, gpu.ps1 and bridge/manage.ps1 before shipping updates.
