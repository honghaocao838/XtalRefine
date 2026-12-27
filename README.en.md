# XtalRefine Portable 3.1

[简体中文](README.md) · **English** · [Pre-release and checksums](https://github.com/honghaocao838/XtalRefine/releases/tag/portable-3.1)

An independent fork of [XtalRefine 0.14.0-beta.1](https://github.com/zyy-skl/XtalRefine/tree/e72dc0af32d35e6407ffdd5f61201a0d7d1e0cb2) for full-matrix least-squares refinement of single-crystal structures. It runs on Windows and Linux, supports native FP64 on older NVIDIA GPUs and defaults to CPU FP64 when no usable NVIDIA GPU is found.

## Download and run

[Windows x64](https://github.com/honghaocao838/XtalRefine/releases/download/portable-3.1/XtalRefine-portable-3.1-windows-x64.zip) · [Linux x64](https://github.com/honghaocao838/XtalRefine/releases/download/portable-3.1/XtalRefine-portable-3.1-linux-x64.tar.gz) · [Linux ARM64](https://github.com/honghaocao838/XtalRefine/releases/download/portable-3.1/XtalRefine-portable-3.1-linux-arm64.tar.gz)

Extract the entire archive. Run `.\xtr.cmd --doctor` on Windows or `./xtr --doctor` on Linux. For an optional installation, use `Setup.cmd` or `./install.sh`. Each package includes .NET 8. Native GPU FP64 also requires CUDA 12 cuBLAS and cuBLASLt.

## Our measurements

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

**3.1 validation**  On Linux x64, the CPU backend matched the upstream CPU reference byte for byte in the parameter CSV, cycle CSV and RES for three synthetic cases over 20 updates each. ARM64 checks ran under QEMU. This release still needs physical GPU testing.

[Usage](source/common/platform/PACKAGE.md) · [Build](source/README.md) · [All benchmarks](bench/README.md) · [Upstream guide](UPSTREAM.md) · [MIT license](LICENSE.txt)
