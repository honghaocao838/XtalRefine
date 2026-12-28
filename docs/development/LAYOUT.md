# Repository layout

[GPU build and packaging](BUILD.md) · [Windows setup](../../packaging/windows/src/README.md) · [Linux packages](../../packaging/linux/README.md)

| Directory | Contents |
| --- | --- |
| [src/core](../../src/core) | Shared refinement code and original Windows sources for compatibility tests |
| [src/platform](../../src/platform) | Build manifest, shared portable code and target-specific files for x64 and Linux ARM64 |
| [src/gpu](../../src/gpu) | GPU engine entry point, device selection and runtime loader |
| [integrations/olex2](../../integrations/olex2) | Current Olex2 add-on, installation scripts and bridge tests |
| [packaging/windows](../../packaging/windows) | Setup, Update, native launcher and GPU probe |
| [packaging/linux](../../packaging/linux) | Linux archives, Debian packages and package checks |
| [data](../../data) | Scattering, absorption, dispersion and space group tables |
| [scripts](../../scripts) | Reference table generators and compatibility build preparation |
| [tests](../../tests) | Layout checks and the upstream regression suite |
| [bench](../../bench) | Historical benchmarks and synthetic fixtures |

## Selecting sources

Each row in [files.tsv](../../src/platform/files.tsv) selects one source for a path in the temporary build tree. The 83 core files come from `src/core`. Shared and platform-specific files supply the remaining sources. The GPU preparation scripts then apply the GPU sources, keeping the ARM64 CUDA loader and package implementation on ARM64. Edit the selected source and regenerate the build tree in a fresh directory.

Run `python3 tests/layout.py` from the repository root to check all targets and the documentation links.

## Earlier versions

[Upstream notes](../archive/UPSTREAM.md) and [Portable 3.1](../archive/PORTABLE_3.1.en.md) describe historical releases. The [3.1 installer builders](../../packaging/portable-3.1) use the shared Windows native tools.

For the old Windows regression suite, prepare an isolated tree with Python 3.10 or later. Run the archived [build commands](../archive/BUILD.md) inside that tree. Its Olex2 loader is for compatibility tests only.

```sh
python3 scripts/prepare_upstream.py out/upstream
cd out/upstream
python3 tests/bridge_smoke.py
```

## Publishing

Keep binaries in GitHub Releases. Create the version tag from the reviewed source and upload the six packages and two SHA-256 files to a draft with the same tag. The [release workflow](../../.github/workflows/release.yml) on main checks the draft against the versioned filenames and the Windows checksums in the tag. Run it with **Publish** disabled to verify only. Enable **Publish** to make the verified draft public. This workflow applies to tags using the current layout.
