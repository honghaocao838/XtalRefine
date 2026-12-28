# XtalRefine GPU · Windows 3.3.3 · Linux 3.3.2

**简体中文** · [English](README.en.md) · Windows x64 · Linux x64 / ARM64 · NVIDIA GPU

| 平台 | 安装包 | 升级包或免安装版 |
|---|---|---|
| Windows x64 | [Setup](https://github.com/honghaocao838/XtalRefine/releases/download/gpu-3.3.3/XtalRefine-GPU-3.3.3-Setup-x64.exe) | [Update 3.1–3.3.2](https://github.com/honghaocao838/XtalRefine/releases/download/gpu-3.3.3/XtalRefine-GPU-3.3.3-Update-x64.exe) |
| Linux x64 | [amd64.deb](https://github.com/honghaocao838/XtalRefine/releases/download/gpu-3.3.2/xtalrefine-portable_3.3.2-1_amd64.deb) | [tar.gz](https://github.com/honghaocao838/XtalRefine/releases/download/gpu-3.3.2/XtalRefine-GPU-3.3.2-linux-x64.tar.gz) |
| Linux ARM64 | [arm64.deb](https://github.com/honghaocao838/XtalRefine/releases/download/gpu-3.3.2/xtalrefine-portable_3.3.2-1_arm64.deb) | [tar.gz](https://github.com/honghaocao838/XtalRefine/releases/download/gpu-3.3.2/XtalRefine-GPU-3.3.2-linux-arm64.tar.gz) |

[Windows SHA-256](gpu/SHA256SUMS.txt) · [Linux SHA-256](https://github.com/honghaocao838/XtalRefine/releases/download/gpu-3.3.2/SHA256SUMS-linux.txt)

**Linux** 提供[命令行和 worker](gpu/linux/README.md)，不含 Olex2 安装向导。DEB 会升级原 3.1 软件包。若需保留旧版，请将 tar.gz 解压到另一目录。

**Windows** · 安装前请关闭 Olex2。安装程序会在集成前自动备份 Olex2 启动脚本。重启后在 Work → Refine 中选择 XtalRefine。精修引擎沿用 3.3.1，自动选择 Ozaki-7 或 GPU FP64。GPU FP64 需要 CUDA 12 的 cuBLAS 和 cuBLASLt，不回退到 CPU。

**3.3.3** · Work → Naming → Automatic Hydrogen Naming 控制精修前是否按母原子更新氢标签。取消勾选可保留自定义标签。

[显卡与 cuBLAS 说明](gpu/windows/src/README.md) · [源码构建](gpu/BUILD.md)

**Academic Software License v1.0** · 仅限[第 13 条](LICENSE.txt)规定的非商业学术用途。收费解析及商业产品研发等用途须另行取得授权。[上游及旧版 MIT 授权](source/common/LICENSE.txt)和[第三方许可](licenses/THIRD-PARTY.txt)继续有效。

## 历史版本 · Portable 3.1

[安装包与校验值](https://github.com/honghaocao838/XtalRefine/releases/tag/portable-3.1)

基于 [XtalRefine 0.14.0-beta.1](https://github.com/zyy-skl/XtalRefine/tree/e72dc0af32d35e6407ffdd5f61201a0d7d1e0cb2) 的探索性分支，用于单晶结构全矩阵最小二乘精修。支持 Windows 和 Linux，可在较早的 NVIDIA 显卡上使用原生 FP64。没有可用的 NVIDIA GPU 时，默认自动回退到 CPU FP64。

### 下载与运行

| 系统 | 安装包 | 免安装版 |
|---|---|---|
| Windows x64 | [EXE](https://github.com/honghaocao838/XtalRefine/releases/download/portable-3.1/XtalRefine-Portable-3.1-Setup-x64.exe) | [ZIP](https://github.com/honghaocao838/XtalRefine/releases/download/portable-3.1/XtalRefine-portable-3.1-windows-x64.zip) |
| Linux x64 | [DEB](https://github.com/honghaocao838/XtalRefine/releases/download/portable-3.1/xtalrefine-portable_3.1-1_amd64.deb) | [tar.gz](https://github.com/honghaocao838/XtalRefine/releases/download/portable-3.1/XtalRefine-portable-3.1-linux-x64.tar.gz) |
| Linux ARM64 | [DEB](https://github.com/honghaocao838/XtalRefine/releases/download/portable-3.1/xtalrefine-portable_3.1-1_arm64.deb) | [tar.gz](https://github.com/honghaocao838/XtalRefine/releases/download/portable-3.1/XtalRefine-portable-3.1-linux-arm64.tar.gz) |

[安装程序](packaging/README.md)会显示版本、CPU 和检测到的显卡。Windows 从开始菜单打开 **XtalRefine CLI**，运行 `XtalRefine.exe --doctor`。Debian 或 Ubuntu 使用 `sudo apt install ./xtalrefine-portable_3.1-1_$(dpkg --print-architecture).deb` 安装，再运行 `xtalrefine --doctor`。

安装包已含 .NET 8。原生 GPU FP64 需要 CUDA 12 的 cuBLAS 和 cuBLASLt，缺少时可指定 `--backend cpu`。

### 我们的实测

在同一台 RTX 3090 主机上，SHELXL 跑 HKUST-1 更快。测试 710 个参数的 CCDC 2160090 时，Ozaki-7 用时 **0.766 秒**，SHELXL 用时 **1.918 秒**。

下表为早期 `gpu-study.2` 和 Linux SHELXL 2025/1 的实测。每行在同一主机上串行运行，各完成 20 次有效更新，耗时单位为秒，包含启动和读写。

| 显卡 | 样例 | SHELXL 线程 | SHELXL | GPU FP64 | Ozaki-7 |
|---|---|---:|---:|---:|---:|
| RTX 3090 | HKUST-1 | 1 | 0.265 | 0.815 | 0.565 |
| RTX 3090 | NU-1301 | 14 | 3.671 | 2.469 | 2.320 |
| RTX 3090 | CCDC 2160090 | 14 | 1.918 | 1.167 | 0.766 |
| RTX 3090 | Mn-MIL-101 | 14 | 4.974 | 3.320 | 2.569 |
| RTX 3090 | CCDC 2179627 † | 14 | 86.427 | 17.494 | 3.272 |
| GTX 1080 Ti | NU-1301 | 7 | 5.624 | 3.301 | — |
| A800 | CCDC 2179627 † | 18 | 72.779 | 2.468 | 2.418 |

† XtalRefine 达到轮数上限，未收敛。各主机 CPU 不同，部分样例参数数目也有差异。单次计时只用于比较速度，不能证明结果等价。[环境、原始计时表和方法](bench/history/README.md)

**3.1 验证**　Linux x64 上，三个合成样例各运行 20 轮，CPU 路径的参数表、逐轮记录和 RES 与上游 CPU 参考结果逐字节一致。ARM64 仅通过 QEMU 验证，已识别 GTX 1660 Ti 为 sm_75，尚需在备齐 cuBLAS 的环境验证 GPU 计算。

[使用说明](source/common/platform/PACKAGE.md) · [源码构建](source/README.md) · [完整基准](bench/README.md) · [上游说明](UPSTREAM.md) · [MIT 许可](source/common/LICENSE.txt)
