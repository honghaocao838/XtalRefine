# Historical GPU timings against SHELXL

These measurements used XtalRefine 0.14.0-beta.1+gpu-study.2 and Linux SHELXL 2025/1. They predate the current automatic CPU fallback. The CPU times in these tables are for SHELXL only. Each row compares programs on the same host. The GPU and CPU assignments, memory limits and drivers varied between hosts.

## Twenty-update experiment

| GPU | Compute target | CPU | CPU time quota in logical CPUs | RAM limit in GiB |
|---|---|---|---:|---:|
| GTX 1080 Ti | sm_61 | Xeon E5-2680 v4 | 7 | 30 |
| RTX 3080 Ti | sm_86 | Xeon Gold 6248 | 10 | 30 |
| RTX 3090 | sm_86 | Xeon Gold 6330 | 14 | 90 |
| A800 SXM4 80 GB | sm_80 | Xeon Platinum 8374C | 18 | 120 |

The systems ran Ubuntu 22.04 x64 with .NET 8.0.34. Timings cover process launch, reading input, refinement, output and exit. Staging and verification were outside the timed interval. The programs used identical prepared inputs per case, LIST 4 and no difference map. Each timed job finished 20 effective updates. The final SHELXL pass with zero active parameters was excluded from that count. Job intervals on each host were disjoint. Other tenants could affect performance.

- **models-20.csv** gives one elapsed time per full model, host and implementation. Every time column ends in `_s` and uses seconds. Blank Ozaki-7 cells indicate that this mode was unavailable on the GTX 1080 Ti. SHELXL reported the thread counts shown in the table. The GPU processes used `DOTNET_PROCESSOR_COUNT=8`, a managed runtime setting.
- **controls-20.csv** gives the first pass of a synthetic parameter sweep. Each model has 128 carbon sites in P -1. The first n sites vary, giving 9n + 1 parameters. M denotes reflections and P denotes parameters. Within each M series the reflection file is fixed. The 4,000-reflection set is the lower-resolution prefix of the 10,000-reflection set. All control runs passed the XtalRefine shift checks where applicable.
- **threads-20.csv** gives a separate SHELXL thread scan on two synthetic controls. The two independent runs at each setting use blocking waits. Mean busy logical CPUs is the arithmetic mean of process CPU seconds divided by wall seconds for each run. A quota limits available CPU time even when the thread count is higher.

The main model and control timings used blocking waits on the GTX 1080 Ti host. The other three hosts used timeout polling, which can add up to about 0.05 seconds to the observed time. Differences of this size or small relative differences in single runs cannot support a reliable ranking. Values are rounded to milliseconds.

## Interpretation

NU1301 has only one adjustable scale parameter. MnMIL101 used the explicit XtalRefine option to allow extreme restraints. For MnMIL101 and CCDC2179627 the programs reported different parameter counts. The XtalRefine restraint Jacobian rank can also vary with arithmetic or hardware. The solve and trial columns describe XtalRefine work beyond the accepted update count. On each host with both GPU modes these counts agreed between modes. The `cycle_limit` status denotes a saved result at the update limit without passing the shift criteria. Elapsed time alone cannot establish convergence, equivalent objective functions or matching uncertainty estimates.

## Separate four-update experiment

**supplement-4.csv** reports earlier four-update runs on an RTX 4090 D and an RTX 5090. Each time is the mean of two fresh processes per implementation. These runs used LIST 0, disabled difference maps and eight verified SHELXL threads. The RTX 4090 D host reported a generic Intel CPU identifier and a 16-CPU quota. The RTX 5090 host reported a Xeon Platinum 8470Q and a 25-CPU quota. Input identity was checked within this experiment. Keep these measurements separate because the output settings and cycle budget change the share of process startup and file I/O.
