# Timing Analysis and Adder Design Decisions

**Decision:** replace the CPU's three adders with a 32-bit sparse Kogge-Stone adder (sparsity 4): eight groups of 4 bits, with a prefix tree that computes only the carry into each group.

**Result:** the estimated clock cycle drops from **87 to 38 gate delays**. The adder is 2 gate delays slower than a full prefix tree, but uses about 40% fewer gates and a quarter of the long wires.

**What synthesis showed:** the CPU clock period drops from 1,925 to 894 ps (2.15x) when the tool keeps the written structure, and from 947 to 789 ps (1.20x) when it may restructure the logic. See [Synthesis results](Synthesis_Results_EN.md).

> Figures in gate delays are hand estimates without wire delay. Figures in picoseconds are synthesis results. See [Assumptions and limits](#assumptions-and-limits).

![Adder comparison](Adder_Comparison.png)

## The problem

The critical path of the CPU is in the EX stage. In the original ripple-carry adder every bit waits for the carry of the bit below it, so the carry chain alone takes 63 of the 87 gate delays, about 72% of the cycle.

## Alternatives

| | Ripple carry | Full Kogge-Stone | **Sparse, groups of 4** |
|---|---|---|---|
| Adder delay (gate delays) | 63 | 12 | **14** |
| Gates (addition only) | 160 | 451 | **274** |
| Long wires in the tree | 0 | 108 | **27** |
| Estimated CPU cycle | 87 | 36 | **38** |
| Estimated cycle speedup | 1.00x | 2.42x | **2.29x** |

- A long wire crosses four or more bit columns.
- The ripple count includes 3-input gates, while the other two use only 2-input gates, so the gate comparison with ripple is approximate.
- The CPU cycle assumes that all three adders are replaced.

## Why the sparse tree

1. **Small time difference:** 2 gate delays out of 38, about 5% of the cycle.
2. **Large hardware saving:** 274 gates instead of 451.
3. **Fewer long wires:** the estimate ignores wire delay, which favors the full tree. On real silicon the gap may shrink or even reverse.
4. **Readable structure:** the group logic and the tree can be understood separately.

## What synthesis showed

| | Ripple carry | Full Kogge-Stone | **Sparse, groups of 4** |
|---|---|---|---|
| Adder delay (ps) | 1,479 | 387 | **408** |
| Adder area (µm²) | 390 | 745 | **533** |
| CPU clock period (ps) | 1,925 | 863 | **894** |

These figures are for the structure as written. The selected adder is 6% slower than the full tree and 29% smaller, and the whole CPU is 3% slower with it. In the ripple CPU only the ALU adder is a ripple chain; the tool chose the structure of the other two.

## Why groups of 4

In this model, groups of 2 or 8 also give 14 gate delays, because the total number of levels stays at five. Smaller groups enlarge the tree and its wiring; larger groups add internal logic and load on the group carry. Four is the middle point. The other sizes were not implemented or measured.

## How it works

| Step | Gate delays |
|---|---|
| Generate / propagate for each bit | 1 |
| Combine 4 bits into group G and P (2 levels) | 4 |
| Prefix tree across the 8 groups (3 levels) | 6 |
| Carries inside each group | 2 |
| Sum | 1 |
| **Total** | **14** |

A group's G and P do not depend on its incoming carry, so all groups compute them in parallel.

**Subtraction** uses the same hardware: `a - b = a + ~b + 1`. Inverting `b` costs one XOR per bit (one gate delay, counted separately from the 14). The `+1` enters the tree as the initial carry, so it needs no extra level.

## Why all three adders were replaced

With only the ALU adder replaced, the PC+4 path would become critical and the cycle would be 70 (assuming synthesis builds the other adders as ripple chains). The new adder is therefore used in:

- the ALU ([`ALU.v`](../rtl/ALU.v))
- PC+4 and the branch target (both through [`Adder.v`](../rtl/Adder.v))

| Stage | Before | After |
|---|---|---|
| IF | 70 | 27 |
| ID | 18 | 18 |
| **EX** | **87** | **38** |
| MEM | 26 | 26 |
| WB | 14 | 14 |

The table was computed when the register file was still written on the falling edge. ID and WB therefore had half-cycle paths, whose delay is doubled in the table. The write has since moved to the rising edge, with a bypass inside the register file.

## Next improvement (not implemented)

`beq` currently waits for the subtraction, the result mux and the zero check. Comparing the forwarded operands directly needs no carries. It would shorten the branch path from 38 to 18, leaving the ALU result path critical at 34.

By the hand estimate, this would shorten the cycle by about 10%. The register-file write no longer limits it, because it now has a full cycle. The gain has not been measured in synthesis.

## Assumptions and limits

| Element | Gate delays |
|---|---|
| Gate with up to 3 inputs | 1 |
| 2-input mux, or register enable | 2 |
| Register clock-to-output | 2 |
| Setup time | 1 |
| Read from a 256-word memory | 22 |

- In the hand estimate, wire delay is not counted, and fan-out is counted only in the memories.
- A slower memory can change the conclusion: above 33 gate delays per read IF becomes critical, and above 34 MEM exceeds EX.
- Synthesis excludes the memories and estimates wire load statistically. A real clock frequency also requires placement and routing.

## Source files

- Selected adder: [`Grouped_Adder_Nbit.v`](../rtl/Grouped_Adder_Nbit.v), testbench [`Grouped_Adder_Nbit_tb.sv`](../tb/Grouped_Adder_Nbit_tb.sv)
- Alternatives: [`Full_Adder_Nbit.v`](../rtl/Full_Adder_Nbit.v), [`Fast_Adder_Nbit.v`](../rtl/Fast_Adder_Nbit.v)
