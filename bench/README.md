# Benchmark notes

These are historical Linux measurements on one RTX 3090 system and a separate [multi-host comparison](history/README.md). The measured builds predate portable 3.1. The release checks for portable 3.1 are listed in [the Portable 3.1 archive](../docs/archive/PORTABLE_3.1.en.md). There are no new GPU timings for that build.

## One host, 20 updates

The host ran Ubuntu 22.04.5, NVIDIA driver 595.71.05 and .NET 8.0.34. It had a Xeon Gold 6330, a 14-logical-CPU time quota, a 90 GiB memory limit and an RTX 3090 with 24 GB of memory. Each job ran in a new process. Timings include startup, input processing, refinement, output and exit. Input staging and verification are outside the timed interval. CPU and GPU jobs ran serially. Other tenants may affect wall time.

| Case | CPU limit | P (XTR / XL) | Pairs | XTR CPU (s) | XL (s) | CPU / XL | GPU FP64 (s) | Ozaki-7 (s) |
|---|---:|---:|---:|---:|---:|---:|---:|---:|
| CCDC2160090 | 14 | 710 / 710 | 1 | 12.137 | 1.480 | 8.20 | — | — |
| HKUST1 | 14 | 36 / 36 | 3 | 0.990 | 0.254 | 3.89 | — | — |
| MnMIL101 | 14 | 678 / 674 | 1 | 188.012 | 4.718 | 39.85 | 3.217 | 2.515 |
| NU1301 | 14 | 1 / 1 | 1 | 163.955 | 3.657 | 44.83 | 2.368 | 2.161 |
| M04000P0073 | 14 | 73 / 73 | 1 | 0.840 | 0.215 | 3.91 | — | — |
| M04000P0325 | 1 | 325 / 325 | 1 | 9.558 | 0.810 | 11.80 | — | — |
| M04000P0325 | 8 | 325 / 325 | 2 | 1.930 | 0.420 | 4.59 | — | — |
| M04000P0325 | 14 | 325 / 325 | 2 | 1.570 | 0.419 | 3.75 | — | — |
| M04000P0721 | 14 | 721 / 721 | 1 | 4.724 | 1.022 | 4.62 | — | — |

Recompute the table with `python3 summarize.py`. Values are medians over each implementation's wall times. The ratio divides the two CPU medians. A dash means no GPU timing was included for that condition. Single observations provide limited evidence for small differences.

### Implementations and workload checks

- [cpu-pairs.csv](cpu-pairs.csv) contains 13 pairs. The XtalRefine CPU reference uses the original numerical sources at `e72dc0a`, compiled for Linux x64 and .NET 8. Only the Windows-specific input hash provider was replaced with `SHA256.Create()`. SHELXL was the Linux 2025/1 multi-CPU build. We matched prepared INS, HKL and any FAB file by digest, used LIST 4 and disabled difference maps. Reflection counts and the 20 accepted updates were checked separately. SHELXL's final evaluation with zero active parameters does not count as an update.
- Both CPU programs used the same affinity mask covering logical CPUs 0 through n−1. XtalRefine used `DOTNET_PROCESSOR_COUNT=n` and `--backend cpu --cycles 20 --no-map`. SHELXL ran with `-tn`, where n is the CPU limit, for example `-t14`. The reported thread count was checked. `cpu_equiv` is process user plus system CPU time divided by wall time. It measures mean CPU consumption, not the number of threads created. The `normal` and `trial` columns cover application stages.
- [gpu-replays.csv](gpu-replays.csv) contains four independent runs using `0.14.0-beta.1+gpu-study.3.fp64`, with native FP64 fusion disabled. The GPU host environment used eight managed processors without the CPU measurements' affinity restriction. All runs used the same prepared inputs as their CPU counterparts. Both GPU modes produced the same normal rank within each case. The restraint Jacobian rank differed by one in MnMIL101.
- NU1301 has 317 atoms, 192 symmetry operations and a single free scale. Structure-factor evaluation still dominates. MnMIL101 used `--allow-extreme-restraints` and required 25 XtalRefine attempts for 20 accepted steps. Its reported parameter counts differ between programs. These workload differences matter when interpreting timing ratios. Fixed-cycle measurements do not establish convergence or scientific equivalence.

## Reproducible inputs

The three `synthetic` folders contain artificial P −1 models with 128 carbon atoms, identical HKL files containing 4,000 observations and 73, 325 or 721 independent parameters. The suffix in each folder name is the parameter count. Only these generated inputs and the upstream examples are supplied. Experimental structures, raw logs, machine identifiers and third-party executables are excluded.

For a functional replay from the `bench` directory, set `XTR` to an installed launcher and use a new output directory. Commands below are for Bash. A forced GPU run will fail on a CPU-only host. For a CPU-only replay omit the two lines starting with XTR_MATH.

```bash
mkdir replay
for folder in synthetic/M*; do
    id=$(basename "$folder")
    model="$folder/case.ins"
    "$XTR" "$model" --backend cpu --cycles 20 --no-map --output "replay/$id-cpu"
    XTR_MATH=fp64 "$XTR" "$model" --backend gpu --cycles 20 --no-map --output "replay/$id-fp64"
    XTR_MATH=ozaki7 "$XTR" "$model" --backend gpu --cycles 20 --no-map --output "replay/$id-ozaki7"
done
```

For timing studies, record the exact binary version, GPU mode, CPU affinity, thread limits, actual accepted steps, stopping state, parameter counts and both matrix ranks. Compare whole-process timing separately from persistent-worker timings. The source includes [a Linux GPU worker harness](../src/platform/common/linux/BENCH.md).
