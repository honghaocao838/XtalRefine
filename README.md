# XtalRefine GPU

**简体中文** · [English](README.en.md) · [版本记录](https://github.com/honghaocao838/XtalRefine/releases)

XtalRefine GPU 用 NVIDIA GPU 加速单晶结构的全矩阵最小二乘精修。它读取 SHELX 格式的指令文件（.ins）和反射数据（.hkl），对 F² 进行精修，输出结构模型（.res）和诊断报告。

Windows 用户可以直接在 Olex2 中精修。Windows 和 Linux 都提供命令行工具，适合批量处理。

## 下载

需要兼容的 NVIDIA 显卡和驱动。GPU 版不支持 CPU 回退。仅限非商业学术用途。

| 平台 | 安装包 | 升级包或免安装版 |
|---|---|---|
| Windows x64 · 1.0.5（20261229） | [Setup](https://github.com/honghaocao838/XtalRefine/releases/download/v1.0.5/XtalRefine-GPU-1.0.5-Setup-x64.exe) | [Update 1.0.3–1.0.4 / 3.1–3.3.5](https://github.com/honghaocao838/XtalRefine/releases/download/v1.0.5/XtalRefine-GPU-1.0.5-Update-x64.exe) |
| Linux x64 · 1.0.5（20261229） | [amd64.deb](https://github.com/honghaocao838/XtalRefine/releases/download/v1.0.5/xtalrefine-portable_1.0.5-1_amd64.deb) | [tar.gz](https://github.com/honghaocao838/XtalRefine/releases/download/v1.0.5/XtalRefine-GPU-1.0.5-linux-x64.tar.gz) |
| Linux ARM64 · 1.0.5（20261229） | [arm64.deb](https://github.com/honghaocao838/XtalRefine/releases/download/v1.0.5/xtalrefine-portable_1.0.5-1_arm64.deb) | [tar.gz](https://github.com/honghaocao838/XtalRefine/releases/download/v1.0.5/XtalRefine-GPU-1.0.5-linux-arm64.tar.gz) |

[Windows SHA-256](packaging/windows/SHA256SUMS.txt) · [Linux SHA-256](https://github.com/honghaocao838/XtalRefine/releases/download/v1.0.5/SHA256SUMS-linux.txt)

## 快速开始

**Windows 与 Olex2**

1. 关闭 Olex2。首次安装运行 **Setup**，从 1.0.3、1.0.4 或 3.1 至 3.3.5 升级运行 **Update**。
2. 显卡检测通过后，从列表选择 Olex2，或浏览到 olex2.exe。切换目录时会移除旧启动项，修改前自动备份。受保护的目录需要管理员授权。
3. 重新打开 Olex2，载入结构，在 **Work → Refine** 中选择 **XtalRefine**。

在控制面板卸载 **XtalRefine GPU** 会同时移除关联插件。单独卸载 **XtalRefine for Olex2** 会保留引擎。旧版卸载器失效时，打开安装包，选择 **卸载已安装版本**。

Olex2 默认将 CSV 放入项目的 `olex2/XtalRefine` 或 `XtalRefine` 子目录。用 `spy.xtr.audit(off)` 关闭 CSV，`spy.xtr.audit(normal)` 恢复默认，`spy.xtr.audit(on)` 导出完整诊断。CIF 默认省略引擎专用字段。需要详细诊断时，在启动前设置环境变量 `XTR_CIF_DIAGNOSTICS=1`。

将单数据块的原始实验 CIF 放在输入文件旁，例如 sample.ins 配 sample.original.cif。命令行导出 CIF 时会补充仪器、温度、晶体外观与尺寸、吸收校正和采集软件等缺失字段，保留输入中的 TEMP 和 SIZE。Olex2 中手动编辑及合并设置优先。此导入不会继承原子、化学式、精修统计和嵌入文件。

<img src="docs/images/installer/olex2-zh.png" width="600" alt="勾选安装 Olex2 插件，核对下方显示的 Olex2 目录">

<details>
<summary>查看 GPU 检测、cuBLAS 配置和安装完成界面</summary>

**GPU 检测通过**

图中的 GTX 1660 Ti 使用 GPU FP64。若显示 GPU Ozaki-7，测试通过后也可以直接点“下一步”。

<img src="docs/images/installer/gpu-zh.png" width="600" alt="GPU FP64 计算测试通过">

**未检测到 cuBLAS 12**

先点“自动查找 cuBLAS”。知道运行库位置时，可手动选择同时包含 cuBLAS 和 cuBLASLt 的目录。本机没有这两个库时，再点“下载 cuBLAS”。

<img src="docs/images/installer/cublas-zh.png" width="600" alt="未检测到 cuBLAS 时可自动查找、手动选择目录或下载">

**安装完成**

要在 Olex2 中精修，请确认“Olex2 插件”一栏显示“已安装”。

<img src="docs/images/installer/finish-zh.png" width="600" alt="安装结果显示 GPU FP64 和已安装的 Olex2 插件">

</details>

**Linux**

在 Debian 或 Ubuntu 上，从下载目录运行以下命令安装并检查 GPU 环境。

```sh
sudo apt install "./xtalrefine-portable_1.0.5-1_$(dpkg --print-architecture).deb"
xtalrefine --doctor
```

DEB 会覆盖已安装的 Portable 3.1。若要保留旧版，请将 tar.gz 解压到单独目录，运行 `./xtr --doctor`。

## 文档

- [Windows 显卡与 cuBLAS 配置](packaging/windows/src/README.md) · [Linux 命令行与 worker](packaging/linux/README.md)
- [已知限制](docs/KNOWN_ISSUES.md) · [与 SHELXL 对比的方法](docs/SHELXL_COMPARISON.md) · [历史性能测试](bench/README.md)
- [源码构建](docs/development/BUILD.md) · [目录说明](docs/development/LAYOUT.md) · [Portable 3.1 下载与验证](docs/archive/PORTABLE_3.1.md)

## 许可

**Academic Software License v1.0** · 仅限[第 13 条](LICENSE.txt)规定的非商业学术用途。收费解析及商业产品研发等用途须另行取得授权。[上游及旧版 MIT 授权](src/platform/common/LICENSE.txt)和[第三方许可](licenses/THIRD-PARTY.txt)继续有效。
