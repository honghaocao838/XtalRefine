# XtalRefine GPU

[简体中文](README.md) · **English** · [Release notes](https://github.com/honghaocao838/XtalRefine/releases)

XtalRefine GPU uses NVIDIA GPUs for full-matrix least-squares refinement of single-crystal structures against F². It reads SHELX instruction files (.ins) and reflection data (.hkl) and writes a refined model (.res) and diagnostic reports.

On Windows, you can refine structures directly in Olex2. Both Windows and Linux provide a command-line interface for batch processing.

## Downloads

The GPU edition requires a compatible NVIDIA GPU and driver. It has no CPU fallback. For non-commercial academic use only.

| Platform | Installer | Update / Archive |
|---|---|---|
| Windows x64 · 1.0.3（20261228） | [Setup](https://github.com/honghaocao838/XtalRefine/releases/download/v1.0.3/XtalRefine-GPU-1.0.3-Setup-x64.exe) | [Update 3.1–3.3.5](https://github.com/honghaocao838/XtalRefine/releases/download/v1.0.3/XtalRefine-GPU-1.0.3-Update-x64.exe) |
| Linux x64 · 1.0.3（20261228） | [amd64.deb](https://github.com/honghaocao838/XtalRefine/releases/download/v1.0.3/xtalrefine-portable_1.0.3-1_amd64.deb) | [tar.gz](https://github.com/honghaocao838/XtalRefine/releases/download/v1.0.3/XtalRefine-GPU-1.0.3-linux-x64.tar.gz) |
| Linux ARM64 · 1.0.3（20261228） | [arm64.deb](https://github.com/honghaocao838/XtalRefine/releases/download/v1.0.3/xtalrefine-portable_1.0.3-1_arm64.deb) | [tar.gz](https://github.com/honghaocao838/XtalRefine/releases/download/v1.0.3/XtalRefine-GPU-1.0.3-linux-arm64.tar.gz) |

[Windows SHA-256](gpu/SHA256SUMS.txt) · [Linux SHA-256](https://github.com/honghaocao838/XtalRefine/releases/download/v1.0.3/SHA256SUMS-linux.txt)

## Quick start

**Windows with Olex2**

1. Close Olex2. Run **Setup** for a new installation or **Update** to upgrade from versions 3.1 through 3.3.5.
2. After the GPU check, select Olex2 from the list or browse to olex2.exe. Switching removes the previous startup entry. Setup backs up the script and requests permission for protected folders.
3. Restart Olex2, load a structure and choose **XtalRefine** under **Work → Refine**.

Uninstall XtalRefine GPU to remove both components, or XtalRefine for Olex2 to remove just the add-on. If the old uninstaller is missing, choose **Uninstall existing copy** in Setup.

**Linux**

On Debian or Ubuntu, run these commands from the download directory to install the package and check your GPU environment.

```sh
sudo apt install "./xtalrefine-portable_1.0.3-1_$(dpkg --print-architecture).deb"
xtalrefine --doctor
```

The DEB replaces Portable 3.1. To keep both versions, extract the tarball into a separate directory and run `./xtr --doctor`.

## Documentation

- [Windows GPU and cuBLAS setup](gpu/windows/src/README.md) · [Linux CLI and worker](gpu/linux/README.md)
- [Known limitations](docs/KNOWN_ISSUES.md) · [Comparisons with SHELXL](docs/SHELXL_COMPARISON.md) · [Historical benchmarks](bench/README.md)
- [Build from source](gpu/BUILD.md) · [Portable 3.1 downloads and validation](docs/PORTABLE_3.1.en.md)

## License

**Academic Software License v1.0** · Academic non-commercial use only as defined in [section 13](LICENSE.txt). Commercial use requires separate authorization. [Upstream and earlier MIT grants](source/common/LICENSE.txt) and [third-party terms](licenses/THIRD-PARTY.txt) remain in effect.
