# Contributing to XtalRefine

[Build and test](docs/development/BUILD.md) · [Device check](packaging/windows/src/README.md) · [Validation protocol](docs/VALIDATION.md)

## Report an issue

Include the XtalRefine version, operating system, actual backend from the banner, exact steps, expected behavior and observed termination reason. For CUDA problems include the device model, driver version and result of `XtalRefine.exe --doctor`. For Olex2 include its version, the operation used and whether the standalone CLI reproduces the problem.

Prefer a minimal synthetic input pair. Inspect all files before attaching them. CIFs, listings and logs may contain user paths, unpublished structures, embedded instructions and reflection data. Share only material you have permission to distribute. Never attach third-party executables or licensed database exports to a public issue.

## Propose a change

1. Start with a focused test that demonstrates the issue. Keep public fixtures synthetic or document their provenance and redistribution terms.
2. Explain any change to a model, objective, reflection selection or uncertainty. Include before and after values and tolerances.
3. Run the bridge tests and the build checks for your target. For CUDA changes record the architectures built and list the devices tested physically. Compare accepted cycles and output as well as wall time.
4. Keep generated binaries, local configuration and experimental projects outside the source tree. Update the relevant guide and state any remaining limitations.

Please identify the exact version and actual backend when reporting results in research. Citation metadata is provided in `CITATION.cff`.

