# XtalRefine GPU 3.3.2 for Linux

Linux 版提供命令行工具和 worker，不含 Windows 的 Olex2 安装向导。x86_64 选 x64 / amd64，aarch64 选 arm64。沿用 GPU 3.3.1 精修引擎。需要兼容的 NVIDIA GPU 和驱动，不会回退到 CPU。

For Debian or Ubuntu, install the matching package with the command below. This upgrades the Portable 3.1 Debian package in place and removes CPU fallback. To keep the older CLI, extract the tarball into a separate directory and use ./xtr instead of xtalrefine.

```sh
sudo apt install "./xtalrefine-portable_3.3.2-1_$(dpkg --print-architecture).deb"
xtalrefine --version
xtalrefine --verify-package
xtalrefine --list-targets
xtalrefine --doctor
```

The tarball includes .NET 8. Extract the whole directory and keep the hidden .dotnet folder. Run ./xtr --doctor as a normal user before refinement. The x64 build includes sm_60, 61, 70, 75, 80, 86, 89, 90, 100, 103 and 120. ARM64 adds 87 and 121. These are compiled targets. Hardware availability and driver support are checked at runtime.

Ozaki-7 requires a listed sm_80 or newer target with at least 84 KiB opt-in shared memory per block. Native GPU FP64 requires CUDA 12 cuBLAS and cuBLASLt. Set XTR_CUDA_BIN to the absolute directory containing libcublas.so.12 and libcublasLt.so.12. To install the libraries after reviewing NVIDIA terms, use --install-cublas on x64 or ARM64 SBSA. On Jetson use JetPack libraries.

Academic non-commercial use only under Academic Software License v1.0, section 13. See LICENSE.txt for the license and earlier MIT notices. Third-party terms remain in effect.

[Corresponding Linux source](https://github.com/honghaocao838/XtalRefine/tree/gpu-3.3.2-linux)
