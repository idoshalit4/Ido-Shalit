# From a 32-bit ALU to a 5-Stage Pipelined CPU
**Author:** Ido Shalit

This repository contains two projects. The second one is built on top of the first:

1. **[32-bit ALU](#part-1-32-bit-alu)**: a hierarchical, parameterized ALU with self-checking testbenches.
   The ALU on its own, exactly as it was before the CPU work, is tagged [`alu-v1.0`](../../tree/alu-v1.0).
2. **[MiniCPU](#part-2-minicpu-5-stage-pipelined-mips-style-cpu)**: a 5-stage pipelined MIPS-style CPU that reuses the ALU, now with a faster adder inside.
   It includes a forwarding unit, load-use stall detection and branch flushing.
   Two versions are tagged:
   * [`cpu-v1.0`](../../tree/cpu-v1.0): the original CPU, with ripple-carry addition in the ALU.
   * [`cpu-v2.0`](../../tree/cpu-v2.0): sparse Kogge-Stone adders, `R0` hardwired to zero, a register-file bypass and synthesis results.

**Result:** replacing the adders cut the estimated clock period from 1,925 to 894 ps in 45 nm synthesis with the structure as written (947 to 789 ps with full tool optimization). See [Timing and Adder Choice](#timing-and-adder-choice).

All RTL is Verilog / SystemVerilog, simulated with **Icarus Verilog** and inspected in **GTKWave**.

---

## Part 1: 32-bit ALU

### Overview
This project features a complete hierarchical design and verification of a 32-bit ALU. The design process began with logic gate architecture planning and progressed to RTL implementation and extensive functional verification. The RTL is parameterized (`parameter WIDTH`, default 32), so the same modules can build an ALU of any bit width, not just 32.

### 1. Logic Design (Architecture)
The system was initially architected using Logisim to ensure correct data paths and a modular hierarchy. Below is the top-level design, built from smaller sub-components (Full Adders, Logic Units, Shifters, etc.).

![ALU Top Level](schematics/ALU.LOGISIM.png)

*(Note: The project includes detailed structural designs for `FULL_ADDER_8BITS`, `LEFT_SHIFTER`, `LOGIC_UNIT`, and more, which can be found in the [`schematics`](schematics) directory. These Logisim schematics reflect the original 8-bit architecture and were kept as-is; the data-path shape they illustrate is identical for the current 32-bit RTL.)*

### 2. RTL Implementation
The hardware was written in **SystemVerilog**, utilizing both structural and behavioral modeling.
The modules implement the following hierarchy:
* **Arithmetic Unit** (originally an N-bit ripple adder that chains `WIDTH` 1-bit Full Adders using a `generate` loop; now the grouped prefix adder in `Grouped_Adder_Nbit.v`, with the same ports)
* **Logic Unit** (bitwise AND, OR, XOR)
* **Shifter Unit** (Left and Right shifting)
* **Top-Level ALU** (Integrating all units with an OpCode selector)

| OpCode | Operation | OpCode | Operation |
|:------:|-----------|:------:|-----------|
| `000`  | ADD       | `100`  | OR        |
| `001`  | SUB       | `101`  | AND       |
| `010`  | Shift right | `110` | XOR      |
| `011`  | Shift left  |       |          |

Flags: `Zero_Flag` and `Carry_Flag` (for SUB the carry is inverted into a true borrow flag).

### 3. Verification & Simulation
To ensure absolute hardware robustness, verification went beyond basic functional checks. I developed a **self-checking SystemVerilog testbench** designed for automated testing, running a loop of 500 randomized test vectors to validate operations across all modules.

However, since randomized testing can easily miss critical boundary conditions, I deliberately implemented **manual, directed edge-case tests**. These targeted scenarios force extreme hardware states—such as maximum value overflows and zero-result evaluations—to guarantee that the Carry and Zero status flags behave perfectly under pressure.

Extensive unit testing was performed using **Icarus Verilog** and **GTKWave**. Each module was tested individually to ensure correct carry propagation, logic operations, and flag generation before the top-level integration.

#### ALU Top-Level Simulation
![ALU Waves](waveforms/ALU_waves.png)

#### Arithmetic Unit Verification
![Arithmetic Unit Waves](waveforms/Arithmetic_Unit_waves.png)

#### Shifter Unit Verification
![Shifter Waves](waveforms/Shifter_Unit_waves.png)

#### Logic Unit Verification
![Logic Unit Waves](waveforms/Logic_Unit_waves.png)

---

## Part 2: MiniCPU, 5-Stage Pipelined MIPS-Style CPU

### Overview
MiniCPU is a 5-stage pipelined processor (IF → ID → EX → MEM → WB) modelled on the classic pipelined MIPS datapath. The ALU from Part 1 is reused as the EX-stage ALU, with the same ports and behavior; only its internal adder was replaced (see [Timing and Adder Choice](#timing-and-adder-choice)).

The CPU was built in two verified phases:
1. **Basic pipeline**: datapath, control and four pipeline registers. Programs had to avoid hazards by spacing instructions and adding delay-slot nops.
2. **Hazard handling**: forwarding, load-use stall and flush on a taken branch, so programs run correctly with no spacing and no nops.

![MiniCPU Architecture](docs/MiniCPU_Architecture.svg)

*Magenta blocks and wires are the phase-2 hazard-handling hardware.*

### Instruction Set
A small custom 32-bit encoding, MIPS-inspired, with **8 registers** (`R0`–`R7`, 3-bit fields). `R0` is hardwired to zero, so writes to it are ignored.
The full reference is in [`rtl/MiniCPU_Defines.vh`](rtl/MiniCPU_Defines.vh).

| Bits      | R-type            | lw / sw / beq             |
|-----------|-------------------|---------------------------|
| `[31:30]` | Opcode `00`       | Opcode `01` / `10` / `11` |
| `[29:27]` | Rs                | Rs (base / beq operand 1) |
| `[26:24]` | Rt                | Rt (lw dest / sw value / beq operand 2) |
| `[23:21]` | Rd                | Immediate `[23:8]` (16-bit, signed) |
| `[20:18]` | ALU OpCode (Part 1) |                         |

| Instruction        | Meaning                                  |
|--------------------|------------------------------------------|
| `op Rd, Rs, Rt`    | `Rd = Rs op Rt` (any of the 7 ALU operations) |
| `lw Rt, imm(Rs)`   | `Rt = Mem[Rs + imm]`                     |
| `sw Rt, imm(Rs)`   | `Mem[Rs + imm] = Rt`                     |
| `beq Rs, Rt, off`  | if `Rs == Rt`: `PC = PC + 4 + off*4`     |

### Pipeline
| Stage | Hardware |
|-------|----------|
| IF  | `PC`, PC+4 adder, `Instructions_Memory` |
| ID  | `Control_Unit`, `Register_File` (write on posedge, with an internal bypass so ID reads a value written back in the same cycle), `Sign_Extend`, `Hazard_Detection_Unit` |
| EX  | `ALU`, forward muxes + `Forwarding_Unit`, ALUSrc / RegDst muxes, branch-target adder |
| MEM | `Data_Memory`, `PCSrc = Branch AND Zero` |
| WB  | MemtoReg mux back to the register file |

The pipeline registers (`IF_ID_Reg`, `ID_EX_Reg`, `EX_MEM_Reg`, `MEM_WB_Reg`) carry the data and the WB / M / EX control bits still needed further down the pipe.

### Hazard Handling
| Hazard | Solution | Cost |
|--------|----------|------|
| **Data hazard** (result not yet written back) | `Forwarding_Unit` selects the ALU operands from EX/MEM or MEM/WB. EX/MEM is checked first because it holds the newer value. Writes to `R0` are never forwarded, and the `sw` store value is forwarded too. | 0 cycles |
| **Load-use hazard** (`lw` followed by a consumer) | `Hazard_Detection_Unit` freezes `PC` and `IF/ID` and inserts a bubble (control bits forced to 0) into `ID/EX` | 1 cycle |
| **Control hazard** (taken `beq`, decided in MEM) | Flush: `IF/ID` instruction → nop, `ID/EX` and `EX/MEM` control bits → 0, PC loads the target. A taken branch wins over a stall in the same cycle. | 3 cycles (taken), 0 (not taken) |

```
ForwardA = 10 if EX/MEM.RegWrite & EX/MEM.Rd != 0 & EX/MEM.Rd == ID/EX.Rs
         = 01 if MEM/WB.RegWrite & MEM/WB.Rd != 0 & MEM/WB.Rd == ID/EX.Rs    (ForwardB: same with Rt)
stall    = ID/EX.MemRead & (ID/EX.Rt == IF/ID.Rs | (!IF/ID.MemRead & ID/EX.Rt == IF/ID.Rt))
PCWrite  = IF/IDWrite = !stall | PCSrc          Bubble = stall | PCSrc
```

### Verification
Every module has its own self-checking testbench in [`tb/`](tb). On top of those:

| Testbench | What it proves |
|-----------|----------------|
| `Forwarding_Unit_tb`, `Hazard_Detection_Unit_tb` | **Exhaustive**: every input combination (16384 and 4096 cases), compared against a reference model |
| `PC_tb`, `IF_ID_Reg_tb` | Normal operation plus stall (hold), flush, flush during a stall, and reset during a stall |
| `MiniCPU_tb` | The phase-1 program ([`gen_program.py`](tb/gen_program.py)): all 7 ALU operations, lw/sw, taken / not-taken / backward branches, a loop and a HALT loop. It also checks the final registers and memory, a reset in mid-program, and that `R0` is never written. |
| `MiniCPU_Hazard_tb` | A program with **no spacing and no nops** ([`gen_hazard_program.py`](tb/gen_hazard_program.py)). It covers back-to-back dependencies, a register written twice in a row (newest wins), load-use, lw → sw, branches with no delay slots, and a stall in the same cycle as a flush. It also checks for **exactly 3** stall cycles. |
| `MiniCPU_R0_tb` | `R0` always reads zero: writes from an ALU operation and from `lw` are ignored at every forwarding distance, and a nop does not change it. |

### Timing and Adder Choice
The ripple-carry adder was the critical path (about 72% of the estimated cycle). All three CPU adders (ALU, PC+4, branch target) now use a **sparse Kogge-Stone adder** with groups of 4 bits.

| | Ripple carry | Full Kogge-Stone | **Sparse, groups of 4** |
|---|---|---|---|
| Adder delay (gate delays) | 63 | 12 | **14** |
| Gates (addition only) | 160 | 451 | **274** |
| Estimated CPU cycle | 87 | 36 | **38** |

These are hand estimates in unit gate delays, without wire delay. Synthesis (Yosys + ABC, Nangate 45 nm, memories excluded, no place and route) gives:

| CPU | Original adders | New adders | Speedup | Area |
|---|---|---|---|---|
| Structure as written | 1,925 ps | **894 ps** | 2.15x | +8% |
| Fully optimized by the tool | 947 ps | **789 ps** | 1.20x | +9% |

The register file writes on the rising edge and forwards the new value internally (WB → ID). An earlier falling-edge write had only half a cycle and limited the optimized clock to 983 ps.

Details: [Adder design decisions](docs/Adder_Design_Decisions_EN.md), [Synthesis results](docs/Synthesis_Results_EN.md).

### Design Notes
* **8 registers instead of MIPS's 32**: a deliberate "mini" choice; the encoding uses 3-bit register fields.
* The branch is still resolved in MEM, as in the basic datapath. Moving it to EX or ID would cut the taken-branch penalty to 2 or 1 cycles.

---

## Repository Layout
```
rtl/        Verilog sources (ALU + MiniCPU)
tb/         SystemVerilog testbenches + program generators (.py) and programs (.hex)
docs/       MiniCPU architecture diagram, adder design decisions, synthesis results
syn/        Synthesis and timing scripts + gate-level netlists
schematics/ Logisim diagrams of the ALU
waveforms/  GTKWave captures of the ALU tests
```

## Running the Tests
Requires [Icarus Verilog](https://bleyer.org/icarus/) (`iverilog`, `vvp`). Run from the repository root:

```bash
mkdir -p sim                     # build outputs go here (ignored by git)

# any single testbench, e.g. the hazard program:
iverilog -g2012 -I rtl -o sim/minicpu_hazard tb/MiniCPU_Hazard_tb.sv
vvp sim/minicpu_hazard

# regenerate a program after editing its generator:
python tb/gen_hazard_program.py
```

Each testbench prints `=== ... PASSED ===` or the list of mismatches, and dumps a `.vcd` file for GTKWave.
