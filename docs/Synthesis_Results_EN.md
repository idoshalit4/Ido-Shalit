# Synthesis Results

**Bottom line:** with the new adder, the CPU's estimated clock is 2.15x faster when the tool keeps the written structure, and 1.20x faster when the tool may restructure the logic. Area grows by 8% to 9%.

**Date:** 24 December 2026. The hand analysis behind the adder choice is in [Adder design decisions](Adder_Design_Decisions_EN.md).

## Two measurement modes

- **As written:** the tool selects gates, sizes and buffers, with no restructuring step. This measures the design itself.
- **Fully optimized:** the tool also restructures the logic for delay. This measures the design together with the tool's work.

## CPU

| | Original adders | New adders | Change |
|---|---|---|---|
| **As written:** clock period (ps) | 1,925 | **894** | 2.15x faster |
| Estimated frequency (GHz) | 0.52 | 1.12 | |
| Area (µm²) | 6,445 | 6,949 | +8% |
| **Fully optimized:** clock period (ps) | 947 | **789** | 1.20x faster |
| Estimated frequency (GHz) | 1.06 | 1.27 | |
| Area (µm²) | 6,646 | 7,245 | +9% |

Both columns use the same register file: R0 hardwired to zero, posedge write and an internal bypass. The adders are the only difference.

The hand estimate predicted a 2.29x speedup, close to the as-written result.

## Adders alone

| | Ripple carry | Full Kogge-Stone | **Sparse, groups of 4** |
|---|---|---|---|
| **As written:** delay (ps) | 1,479 | 387 | **408** |
| Area (µm²) | 390 | 745 | **533** |
| **Fully optimized:** delay (ps) | 458 | 366 | **373** |
| Area (µm²) | 415 | 867 | **597** |

## Conclusions

1. **Groups of 4 are a good trade-off.** As written, the sparse adder is 6% slower than the full tree and 29% smaller.
2. **The full tree barely helps the whole CPU.** As written, the period is 863 ps versus 894 ps, for 6% more area. With full optimization there is no difference: 790 ps versus 789 ps.
3. **The tool can speed up a ripple adder by itself.** The 2.15x figure is therefore only meaningful together with its measurement mode.

## Register-file bypass

In an earlier version the register file was written on the falling clock edge, so the write had only half a cycle. With full optimization this path limited the clock and cancelled the gain from the new adder.

The register file is now written on the rising edge, and an internal bypass passes the new value to an instruction that reads it in the same cycle.

| CPU with the new adder | Before the bypass | With the bypass |
|---|---|---|
| As written: period (ps) | 895 | 894 |
| As written: area (µm²) | 6,883 | 6,949 |
| Fully optimized: period (ps) | 983 | **789** |
| Fully optimized: area (µm²) | 7,038 | 7,245 |

## Register R0

R0 is hardwired to zero and has no write path. This removes 32 storage bits and reduces the new CPU's area from 7,298 to 6,883 µm² as written, before the bypass was added.

An explicit `write_register != 0` check was also tried. It is correct, but it added logic to the write path, which had only half a cycle at the time, and lengthened the period to 947 ps.

## What the tool changed in the adders

| | Ripple: as written | Ripple: optimized | Sparse: as written | Sparse: optimized |
|---|---|---|---|---|
| Maximum depth (logic gates) | 64 | 18 | 17 | 14 |
| Cells | 233 | 375 | 448 | 587 |

The ripple adder was rebuilt into a tree-like structure. The sparse adder received only local improvements.

## Method

- **Tools:** Yosys 0.72 with ABC, Nangate 45 nm Open Cell Library, typical corner.
- **Settings:** the same 8 recipes for every design in each mode; the fastest result is reported.
- **CPU clock period:** computed by a timing script written for this project. It includes register delay and setup time.
- **Adder delay:** combinational logic only, without registers.

## Functional checks after synthesis

- **Adders:** 60,000 calculations for each reported netlist, no errors.
- **CPU:** the netlists of the new version matched the RTL on 10 random programs of 2,000 cycles each. The CPUs with the original adders and with the full Kogge-Stone tree were not simulated after synthesis.

## Limits

- **Memories are excluded.** A slow memory could set the clock.
- **Wire load is a statistical estimate,** without placement and routing. The frequencies are useful for comparison, not as a silicon prediction.
- **Differences of a few percent** are close to the tool's noise.
- **Power was not measured.**

## Files

- [`run_synth.py`](../syn/run_synth.py): reruns the four syntheses of the new version. The ripple and full Kogge-Stone runs are not included.
- [`sta.py`](../syn/sta.py): computes the clock period.
- [`cpu_optimized.v`](../syn/netlist/cpu_optimized.v) and [`adder_optimized.v`](../syn/netlist/adder_optimized.v): gate-level netlists after optimization.
