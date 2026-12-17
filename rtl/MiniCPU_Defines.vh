// =============================================================================
// MiniCPU_Defines.vh
//
// Architecture reference for the Mini Pipelined MIPS-Style CPU.
// Mirrors the 5-stage pipelined datapath from the course lecture slides
// (Bar-Ilan "תכן לוגי" - pipelining), adapted to this project's existing
// 32-bit ALU and a smaller, custom 8-register ("mini") instruction set.
//
// This file is both documentation and the actual opcode/ALUOp constants
// used across the control/decode modules.
// =============================================================================

// -----------------------------------------------------------------------------
// 1. PIPELINE STAGES (5-stage, lecture-accurate, no forwarding/hazard unit)
// -----------------------------------------------------------------------------
//
//   IF  : Instruction Fetch        - PC addresses Instruction_Memory
//   ID  : Instruction Decode /
//         Register File read       - Control_Unit decodes Opcode;
//                                    Register_File reads Rs/Rt;
//                                    Sign_Extend widens the immediate
//   EX  : Execute /
//         Address calculation      - ALU.v computes the R-type/lw/sw/beq result;
//                                    Branch_Target_Adder computes PC+4+(imm<<2)
//   MEM : Memory access            - Data_Memory read (lw) / write (sw);
//                                    PCSrc = Branch & Zero_Flag decided here
//   WB  : Write back                - Register_File write (RegWrite)
//
// Four pipeline registers sit between the stages, each carrying both DATA and
// the CONTROL signals still needed further down the pipe (control signals
// travel alongside data, exactly like the lecture's WB/M/EX split diagram):
//
//   IF/ID  -> ID/EX  -> EX/MEM  -> MEM/WB
//
// KNOWN, ACCEPTED LIMITATIONS (lecture scope - do not "fix" these):
//   - No forwarding unit: a producer's result is only visible to a consumer
//     if the consumer's ID read happens in the SAME cycle as (or after) the
//     producer's WB write (write-first-half/read-second-half register file).
//     Minimum safe spacing: 2 independent instructions between producer and
//     consumer.
//   - No hazard-detection/stall/flush unit: when a beq is taken, the three
//     instructions already in IF, ID and EX at that point still run to
//     completion as if the branch had not been taken.
//
// -----------------------------------------------------------------------------
// 2. DATAPATH / MODULE MAP (mirrors the lecture's boxes-and-wires diagram)
// -----------------------------------------------------------------------------
//
//   PC.v                  - clocked PC register, sync active-high reset -> 0
//   PC_Plus4_Adder.v      - "Add" box feeding PC+4 (wraps/uses Adder.v)
//   Instruction_Memory.v  - "Instruction memory" box, async-read, $readmemh
//   IF_ID_Reg.v           - pipeline register after IF
//
//   Register_File.v       - "Registers" box: 8 x 32-bit, 3-bit addresses,
//                            nonblocking write / combinational read
//   Sign_Extend.v          - "Sign extend" box: imm16 -> imm32
//   Control_Unit.v         - "Control" box: Opcode -> control signals
//   ID_EX_Reg.v             - pipeline register after ID
//
//   ALU.v                  - "ALU" box (REUSED UNCHANGED from the combinational
//                            ALU project); OpCode[2:0] drives it directly for
//                            R-type, or a forced value for lw/sw/beq
//   Shift_Left_Unit.v       - "Shift left 2" box, applied to the sign-extended
//                            immediate for branch-target calculation
//   Branch_Target_Adder.v  - "Add" box: PC+4 + (imm32<<2)
//   EX_MEM_Reg.v            - pipeline register after EX
//
//   Data_Memory.v           - "Data memory" box: sync write / async read
//   MEM_WB_Reg.v             - pipeline register after MEM
//
//   MiniCPU.v               - top-level wiring of all of the above
//
// -----------------------------------------------------------------------------
// 3. INSTRUCTION ENCODING (32-bit word, custom but MIPS-inspired)
// -----------------------------------------------------------------------------
//
// Common fields (same bit position in both formats):
//   [31:30] Opcode   (2 bits) - instruction class, see OPCODE_* below
//   [29:27] Rs       (3 bits) - operand A / base reg / beq operand 1
//   [26:24] Rt       (3 bits) - operand B reg / lw dest / sw store-val / beq op2
//
// R-type only (Opcode == OPCODE_RTYPE):
//   [23:21] Rd       (3 bits) - destination register
//   [20:18] ALUOp    (3 bits) - verbatim copy of ALU.v's OpCode[2:0], see ALUOP_*
//   [17:0]  reserved         - must be 0
//
// I-type (lw / sw / beq):
//   [23:8]  Immediate (16 bits, signed) - byte offset (lw/sw) or word offset (beq)
//   [7:0]   reserved                    - must be 0
//
// -----------------------------------------------------------------------------
// 4. CONTROL UNIT TRUTH TABLE
// -----------------------------------------------------------------------------
//
//   Opcode | Instr  | RegDst | ALUSrc | MemtoReg | RegWrite | MemRead | MemWrite | Branch | ALUOp
//   -------|--------|--------|--------|----------|----------|---------|----------|--------|------------------
//   00     | R-type |   1    |   0    |    0     |    1     |    0    |    0     |   0    | instr[20:18]
//   01     | lw     |   0    |   1    |    1     |    1     |    1    |    0     |   0    | ALUOP_ADD
//   10     | sw     |   X    |   1    |    X     |    0     |    0    |    1     |   0    | ALUOP_ADD
//   11     | beq    |   X    |   0    |    X     |    0     |    0    |    0     |   1    | ALUOP_SUB
//
//   Signal lifetime (what each pipeline register must still carry):
//     EX-only  : RegDst, ALUSrc, ALUOp
//     MEM-only : MemRead, MemWrite, Branch
//     WB-only  : RegWrite, MemtoReg
//
// -----------------------------------------------------------------------------
// 5. PIPELINE REGISTER CONTENTS
// -----------------------------------------------------------------------------
//
//   IF/ID  : Instruction[31:0], PC_plus4[31:0]
//
//   ID/EX  : RegDst, ALUSrc, ALUOp[2:0],                  (EX-ctrl)
//            MemRead, MemWrite, Branch,                   (M-ctrl)
//            RegWrite, MemtoReg,                           (WB-ctrl)
//            PC_plus4[31:0], Rs_data[31:0], Rt_data[31:0],
//            SignExtImm[31:0], Rt_addr[2:0], Rd_addr[2:0]
//
//   EX/MEM : MemRead, MemWrite, Branch,                   (M-ctrl)
//            RegWrite, MemtoReg,                           (WB-ctrl)
//            BranchTarget[31:0], Zero_Flag, ALU_Result[31:0],
//            Rt_data[31:0] (store-data passthrough), WriteReg[2:0]
//
//   MEM/WB : RegWrite, MemtoReg,                           (WB-ctrl)
//            ReadData[31:0], ALU_Result[31:0], WriteReg[2:0]
//
//   All four: synchronous, active-high sync-reset, clearing every control
//   bit to 0 (bubble) on reset.
//
// -----------------------------------------------------------------------------
// 6. PC / BRANCH DATAPATH
// -----------------------------------------------------------------------------
//
//   PCSrc = EX_MEM.Branch & EX_MEM.Zero_Flag
//   Next PC = PCSrc ? EX_MEM.BranchTarget : PC_plus4_this_cycle
//
// =============================================================================

`ifndef MINICPU_DEFINES_VH
`define MINICPU_DEFINES_VH

// --- Opcode field [31:30] ---
`define OPCODE_RTYPE 2'b00
`define OPCODE_LW    2'b01
`define OPCODE_SW    2'b10
`define OPCODE_BEQ   2'b11

// --- ALUOp field (verbatim copy of ALU.v's OpCode[2:0] encoding) ---
`define ALUOP_ADD 3'b000
`define ALUOP_SUB 3'b001
`define ALUOP_SHR 3'b010
`define ALUOP_SHL 3'b011
`define ALUOP_OR  3'b100
`define ALUOP_AND 3'b101
`define ALUOP_XOR 3'b110

`endif // MINICPU_DEFINES_VH
