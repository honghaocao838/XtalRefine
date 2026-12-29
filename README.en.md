# XtalRefine GPU

[简体中文](README.md) · **English** · [Release notes](https://github.com/honghaocao838/XtalRefine/releases)

XtalRefine GPU uses NVIDIA GPUs for full-matrix least-squares refinement of single-crystal structures against F². It reads SHELX instruction files (.ins) and reflection data (.hkl) and writes a refined model (.res) and diagnostic reports.

On Windows, you can refine structures directly in Olex2. Both Windows and Linux provide a command-line interface for batch processing.

## Downloads

The GPU edition requires a compatible NVIDIA GPU and driver. It has no CPU fallback. For non-commercial academic use only.

| Platform | Installer | Update / Archive |
|---|---|---|
| Windows x64 · 1.0.5（20261229） | [Setup](https://github.com/honghaocao838/XtalRefine/releases/download/v1.0.5/XtalRefine-GPU-1.0.5-Setup-x64.exe) | [Update 1.0.3–1.0.4 / 3.1–3.3.5](https://github.com/honghaocao838/XtalRefine/releases/download/v1.0.5/XtalRefine-GPU-1.0.5-Update-x64.exe) |
| Linux x64 · 1.0.5（20261229） | [amd64.deb](https://github.com/honghaocao838/XtalRefine/releases/download/v1.0.5/xtalrefine-portable_1.0.5-1_amd64.deb) | [tar.gz](https://github.com/honghaocao838/XtalRefine/releases/download/v1.0.5/XtalRefine-GPU-1.0.5-linux-x64.tar.gz) |
| Linux ARM64 · 1.0.5（20261229） | [arm64.deb](https://github.com/honghaocao838/XtalRefine/releases/download/v1.0.5/xtalrefine-portable_1.0.5-1_arm64.deb) | [tar.gz](https://github.com/honghaocao838/XtalRefine/releases/download/v1.0.5/XtalRefine-GPU-1.0.5-linux-arm64.tar.gz) |

[Windows SHA-256](packaging/windows/SHA256SUMS.txt) · [Linux SHA-256](https://github.com/honghaocao838/XtalRefine/releases/download/v1.0.5/SHA256SUMS-linux.txt)

## Quick start

**Windows with Olex2**

1. Close Olex2. Run **Setup** for a new installation or **Update** to upgrade from 1.0.3, 1.0.4 or versions 3.1 through 3.3.5.
2. After the GPU check, select Olex2 from the list or browse to olex2.exe. Switching removes the previous startup entry. Setup backs up the script and requests permission for protected folders.
3. Restart Olex2, load a structure and choose **XtalRefine** under **Work → Refine**.

Uninstall XtalRefine GPU to remove both components, or XtalRefine for Olex2 to remove just the add-on. If the old uninstaller is missing, choose **Uninstall existing copy** in Setup.

Olex2 stores CSV files under `olex2/XtalRefine` or `XtalRefine` in the project folder. Use `spy.xtr.audit(off)` to disable CSV output, `spy.xtr.audit(normal)` to restore defaults or `spy.xtr.audit(on)` for a full audit. CIF files omit engine-specific fields by default. Set `XTR_CIF_DIAGNOSTICS=1` before launch to include them.

Place a single-block experimental CIF beside the input, e.g. sample.original.cif for sample.ins. CLI export fills missing instrument, temperature, crystal appearance and size, absorption correction and data collection fields, preserving TEMP and SIZE. Olex2 edits and configured merge files take precedence. Atoms, formula, refinement statistics and embedded files are excluded from this import.

<img src="docs/images/installer/olex2-en.png" width="600" alt="Select the Olex2 add-on and check the folder shown below it">

<details>
<summary>View GPU checks, cuBLAS options and installation results</summary>

**GPU check passed**

The GTX 1660 Ti shown here uses GPU FP64. If your GPU passes the test in Ozaki-7 mode, click **Continue** as well.

<img src="docs/images/installer/gpu-en.png" width="600" alt="GPU FP64 arithmetic tests passed">

**cuBLAS 12 not detected**

Try **Find cuBLAS** first. If you know where the libraries are, use **Choose folder** to select the directory containing both cuBLAS and cuBLASLt. Use **Download cuBLAS** if you need a local copy.

<img src="docs/images/installer/cublas-en.png" width="600" alt="Find, browse for or download cuBLAS">

**Installation complete**

To refine in Olex2, check that the Olex2 add-on is listed as **Installed**.

<img src="docs/images/installer/finish-en.png" width="600" alt="Installation summary showing GPU FP64 and the installed Olex2 add-on">

</details>

**Linux**

On Debian or Ubuntu, run these commands from the download directory to install the package and check your GPU environment.

```sh
sudo apt install "./xtalrefine-portable_1.0.5-1_$(dpkg --print-architecture).deb"
xtalrefine --doctor
```

The DEB replaces Portable 3.1. To keep both versions, extract the tarball into a separate directory and run `./xtr --doctor`.

## Documentation

- [Windows GPU and cuBLAS setup](packaging/windows/src/README.md) · [Linux CLI and worker](packaging/linux/README.md)
- [Known limitations](docs/KNOWN_ISSUES.md) · [Comparisons with SHELXL](docs/SHELXL_COMPARISON.md) · [Historical benchmarks](bench/README.md)
- [Build from source](docs/development/BUILD.md) · [Repository layout](docs/development/LAYOUT.md) · [Portable 3.1 downloads and validation](docs/archive/PORTABLE_3.1.en.md)

## License

**Academic Software License v1.0** · Academic non-commercial use only as defined in [section 13](LICENSE.txt). Commercial use requires separate authorization. [Upstream and earlier MIT grants](src/platform/common/LICENSE.txt) and [third-party terms](licenses/THIRD-PARTY.txt) remain in effect.
