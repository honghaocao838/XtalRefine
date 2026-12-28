# XtalRefine GPU · Windows 3.3.3 · Linux 3.3.2

[简体中文](README.md) · **English** · Windows x64 · Linux x64 / ARM64 · NVIDIA GPU

| Platform | Installer | Update / Archive |
|---|---|---|
| Windows x64 | [Setup](https://github.com/honghaocao838/XtalRefine/releases/download/gpu-3.3.3/XtalRefine-GPU-3.3.3-Setup-x64.exe) | [Update 3.1–3.3.2](https://github.com/honghaocao838/XtalRefine/releases/download/gpu-3.3.3/XtalRefine-GPU-3.3.3-Update-x64.exe) |
| Linux x64 | [amd64.deb](https://github.com/honghaocao838/XtalRefine/releases/download/gpu-3.3.2/xtalrefine-portable_3.3.2-1_amd64.deb) | [tar.gz](https://github.com/honghaocao838/XtalRefine/releases/download/gpu-3.3.2/XtalRefine-GPU-3.3.2-linux-x64.tar.gz) |
| Linux ARM64 | [arm64.deb](https://github.com/honghaocao838/XtalRefine/releases/download/gpu-3.3.2/xtalrefine-portable_3.3.2-1_arm64.deb) | [tar.gz](https://github.com/honghaocao838/XtalRefine/releases/download/gpu-3.3.2/XtalRefine-GPU-3.3.2-linux-arm64.tar.gz) |

[Windows SHA-256](gpu/SHA256SUMS.txt) · [Linux SHA-256](https://github.com/honghaocao838/XtalRefine/releases/download/gpu-3.3.2/SHA256SUMS-linux.txt)

**Linux** · [CLI and worker](gpu/linux/README.md). The DEB upgrades Portable 3.1 in place. Extract the tarball separately to keep both versions. No Olex2 wizard.

**Windows** · Close Olex2 before installation. Setup backs up the Olex2 startup script before integration. Restart Olex2 and select XtalRefine under Work → Refine. The 3.3.1 engine selects Ozaki-7 or native GPU FP64. FP64 needs CUDA 12 cuBLAS and cuBLASLt. CPU fallback is disabled.

**3.3.3** · Work → Naming → Automatic Hydrogen Naming updates hydrogen labels from their parent atoms before refinement. Clear the checkbox to keep custom labels.

[GPU support](gpu/windows/src/README.md) · [Build from source](gpu/BUILD.md)

**Academic Software License v1.0** · Academic non-commercial use only as defined in [section 13](LICENSE.txt). Commercial use requires separate authorization. [Upstream and earlier MIT grants](source/common/LICENSE.txt) and [third-party terms](licenses/THIRD-PARTY.txt) remain in effect.

## Previous release · Portable 3.1

[Installers and checksums](https://github.com/honghaocao838/XtalRefine/releases/tag/portable-3.1)

An experimental fork of [XtalRefine 0.14.0-beta.1](https://github.com/zyy-skl/XtalRefine/tree/e72dc0af32d35e6407ffdd5f61201a0d7d1e0cb2) for full-matrix least-squares refinement of single-crystal structures. It runs on Windows and Linux, supports native FP64 on older NVIDIA GPUs and defaults to CPU FP64 when no usable NVIDIA GPU is found.

### Download and run

| Host | Installer | Portable |
|---|---|---|
| Windows x64 | [EXE](https://github.com/honghaocao838/XtalRefine/releases/download/portable-3.1/XtalRefine-Portable-3.1-Setup-x64.exe) | [ZIP](https://github.com/honghaocao838/XtalRefine/releases/download/portable-3.1/XtalRefine-portable-3.1-windows-x64.zip) |
| Linux x64 | [DEB](https://github.com/honghaocao838/XtalRefine/releases/download/portable-3.1/xtalrefine-portable_3.1-1_amd64.deb) | [tar.gz](https://github.com/honghaocao838/XtalRefine/releases/download/portable-3.1/XtalRefine-portable-3.1-linux-x64.tar.gz) |
| Linux ARM64 | [DEB](https://github.com/honghaocao838/XtalRefine/releases/download/portable-3.1/xtalrefine-portable_3.1-1_arm64.deb) | [tar.gz](https://github.com/honghaocao838/XtalRefine/releases/download/portable-3.1/XtalRefine-portable-3.1-linux-arm64.tar.gz) |

[Setup](packaging/README.md) reports the build, CPU and detected GPU. Open **XtalRefine CLI** from the Windows Start menu and run `XtalRefine.exe --doctor`. On Debian or Ubuntu, install with `sudo apt install ./xtalrefine-portable_3.1-1_$(dpkg --print-architecture).deb`, then run `xtalrefine --doctor`.

Native GPU FP64 needs CUDA 12 cuBLAS and cuBLASLt. If missing, use `--backend cpu`. The packages include .NET 8.

### Our measurements

On the RTX 3090 host, SHELXL was faster for HKUST-1. For CCDC 2160090 with 710 parameters, Ozaki-7 took **0.766 s** and SHELXL took **1.918 s**.

We measured the earlier `gpu-study.2` build and Linux SHELXL 2025/1. Each row compares sequential runs on the same host for 20 accepted updates. Times are in seconds and include process startup and file I/O.

| GPU | Case | SHELXL threads | SHELXL | GPU FP64 | Ozaki-7 |
|---|---|---:|---:|---:|---:|
| RTX 3090 | HKUST-1 | 1 | 0.265 | 0.815 | 0.565 |
| RTX 3090 | NU-1301 | 14 | 3.671 | 2.469 | 2.320 |
| RTX 3090 | CCDC 2160090 | 14 | 1.918 | 1.167 | 0.766 |
| RTX 3090 | Mn-MIL-101 | 14 | 4.974 | 3.320 | 2.569 |
| RTX 3090 | CCDC 2179627 † | 14 | 86.427 | 17.494 | 3.272 |
| GTX 1080 Ti | NU-1301 | 7 | 5.624 | 3.301 | — |
| A800 | CCDC 2179627 † | 18 | 72.779 | 2.468 | 2.418 |

† XtalRefine reached the cycle limit without converging. CPUs varied by host and parameter counts differed for some models. These single-run timings do not establish numerical equivalence. [Hosts, measurements and methods](bench/history/README.md)

**3.1 validation**  On Linux x64, the CPU backend matched the upstream CPU reference byte for byte in the parameter CSV, cycle CSV and RES for three synthetic cases over 20 updates each. ARM64 checks ran under QEMU. A GTX 1660 Ti was detected as sm_75. GPU arithmetic still needs validation with cuBLAS available.

[Usage](source/common/platform/PACKAGE.md) · [Build](source/README.md) · [All benchmarks](bench/README.md) · [Upstream guide](UPSTREAM.md) · [MIT license](source/common/LICENSE.txt)
