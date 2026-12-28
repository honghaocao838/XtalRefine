# XtalRefine GPU 3.3.5 · Windows x64

精修引擎和 Olex2 插件均为 3.3.5。打开 Olex2 并载入结构，在 Work → Refine 的程序列表中选择 XtalRefine。

在 Work → Naming 中勾选 Automatic Hydrogen Naming，精修前将按母原子更新氢标签。取消勾选可保留自定义标签。

修复 Olex2 1.5 在精修中导出 CIF 时可能出现的文本解包错误。

## 切换 Olex2 和卸载

关闭 Olex2 后运行升级包，在“选择安装内容”页选中目标目录，或浏览到 olex2.exe。切换时移除原目录的启动项，修改前自动备份。受保护的目录需要 Windows 管理员授权。

在控制面板卸载 XtalRefine GPU 可同时移除关联的插件。仅卸载 XtalRefine for Olex2 会保留命令行引擎。旧版卸载器失效时，可运行本安装包，在第一页选择“卸载已安装版本”。项目文件和备份保留。

## 显卡与计算模式

安装包已为下表的 11 个 CUDA 目标预编译 GPU 内核。桌面版和笔记本版按实际计算能力匹配。表中列出代表型号，具体支持情况以本机 GPU 测试为准。

| 代表显卡 / GPU | 核心架构 / Architecture | 编译目标 / CUDA | 默认模式 / Mode |
|---|---|---|---|
| GeForce RTX 50 | Blackwell | sm_120 | Ozaki-7 |
| B300 / GB300 | Blackwell | sm_103 | Ozaki-7 |
| B200 / GB200 | Blackwell | sm_100 | Ozaki-7 |
| H100 / H200 | Hopper | sm_90 | Ozaki-7 |
| GeForce RTX 40 / L4 | Ada Lovelace | sm_89 | Ozaki-7 |
| GeForce RTX 30 / A40 | Ampere | sm_86 | Ozaki-7 |
| A100 / A30 | Ampere | sm_80 | Ozaki-7 |
| GeForce GTX 16 / RTX 20 / T4 | Turing | sm_75 | GPU FP64 |
| V100 / TITAN V | Volta | sm_70 | GPU FP64 |
| GeForce GTX 10 / P40 | Pascal | sm_61 | GPU FP64 |
| P100 / Quadro GP100 | Pascal | sm_60 | GPU FP64 |

Ozaki-7 需要 sm_80 或更高的已编译目标，并且每个线程块可申请至少 84 KiB 共享内存。达不到要求时，程序改用原生 GPU FP64。没有兼容 GPU 或 GPU 测试失败时，程序不会切换到 CPU。

例如，GTX 1660 Ti 采用 Turing 架构（sm_75），不支持本版的 Ozaki-7，因此使用 GPU FP64。本机已用这款显卡完成矩阵测试和样例精修。表格列出编译覆盖范围，其他型号仍需在目标电脑上验证。

## 什么是 cuBLAS？

cuBLAS 是 NVIDIA 提供的 GPU 线性代数库。XtalRefine 的原生 GPU FP64 模式用它计算精修所需的矩阵。配套的 cuBLASLt 用于矩阵乘法。

需要 CUDA 12 的 cublas64_12.dll 和 cublasLt64_12.dll。可在安装器中点击“自动查找 cuBLAS”，或手动选择同时包含这两个文件的目录。已有可用库时无需下载，也无需安装完整的 CUDA Toolkit。

若本机没有可用库，点击“下载 cuBLAS”，选择当前用户目录或指定 Python 环境。安装器会从 PyPI 下载 NVIDIA cuBLAS 12.8.4.1（约 568 MB），校验 SHA-256 并复测 GPU。指定环境时，文件放在该环境的 XtalRefine\cublas-12.8.4.1 子目录，不会覆盖 PyTorch 的 DLL。

## GPU requirements

The 3.3.5 installer includes the 3.3.5 engine. The table shows compiled targets, not a list of individually tested cards. Ozaki-7 requires a listed target of sm_80 or newer with at least 84 KiB of opt-in shared memory per block. Otherwise the engine uses native GPU FP64, which requires CUDA 12 cuBLAS and cuBLASLt. Reuse an existing pair or download the libraries in setup. No full CUDA Toolkit is required. CPU fallback is disabled.

Run `XtalRefine.exe --doctor` for diagnostics or `XtalRefine.exe --list-targets` for the embedded CUDA targets. Keep the launcher, app and .dotnet folders together.

## NVIDIA 官方资料

[cuBLAS 与 cuBLASLt](https://docs.nvidia.com/cuda/cublas/index.html) · [CUDA 计算能力](https://developer.nvidia.com/cuda/gpus) · [早期 GPU](https://developer.nvidia.com/cuda/gpus/legacy)

## 许可 / License

GPU 3.3.5 采用 Academic Software License v1.0（ASL），仅限第 13 条规定的非商业学术用途。收费解析、商业产品研发等用途须另行取得授权。原有 MIT 授权及第三方条款继续有效。许可全文见同目录 LICENSE.txt。

This edition is licensed under the Academic Software License v1.0 for academic non-commercial use as defined in section 13, without warranty. Commercial use requires a separate license. Existing MIT grants and third-party terms remain in effect. See LICENSE.txt.

[对应源码 / Corresponding source](https://github.com/honghaocao838/XtalRefine/tree/gpu-3.3.5)
