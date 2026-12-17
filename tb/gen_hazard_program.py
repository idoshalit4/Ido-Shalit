# Assembles the MiniCPU HAZARD test program into tb/hazard_program.hex.
# Unlike tb/gen_program.py, this program is written WITHOUT any spacing or nops:
# every hazard is left for the hardware (forwarding, load-use stall, flush on taken).
# Data memory is preloaded by the testbench: mem[0] = 5, mem[1] = 3.
ALU = {"add": 0, "sub": 1}

def R(op, rd, rs, rt):
    return (0 << 30) | (rs << 27) | (rt << 24) | (rd << 21) | (ALU[op] << 18)

def I(opc, rs, rt, imm):
    return (opc << 30) | (rs << 27) | (rt << 24) | ((imm & 0xFFFF) << 8)

def lw(rt, imm, rs):  return I(1, rs, rt, imm)
def sw(rt, imm, rs):  return I(2, rs, rt, imm)
def beq(rs, rt, off): return I(3, rs, rt, off)   # target = PC + 4 + off*4

prog = [
    (lw(1, 0, 0),        "lw  R1, 0(R0)     ; R1 = 5"),
    (lw(2, 4, 0),        "lw  R2, 4(R0)     ; R2 = 3"),
    (R("add", 3, 1, 2),  "add R3, R1, R2    ; load-use on R2 -> 1 stall; R1 from MEM/WB; R3 = 8"),
    (R("add", 3, 3, 3),  "add R3, R3, R3    ; R3 from EX/MEM; R3 = 16"),
    (R("add", 3, 3, 1),  "add R3, R3, R1    ; R3 written twice in a row: the newest (EX/MEM) wins; R3 = 21"),
    (R("sub", 4, 3, 2),  "sub R4, R3, R2    ; R3 from EX/MEM, R3 also in MEM/WB (older 16); R4 = 18"),
    (sw(4, 8, 0),        "sw  R4, 8(R0)     ; store value forwarded from EX/MEM; mem[2] = 18"),
    (lw(5, 8, 0),        "lw  R5, 8(R0)     ; R5 = 18"),
    (sw(5, 12, 0),       "sw  R5, 12(R0)    ; lw -> sw: 1 stall, then MEM/WB forward; mem[3] = 18"),
    (beq(5, 4, 3),       "beq R5, R4, +3    ; 18 == 18 -> taken to index 13, no delay-slot nops"),
    (R("add", 6, 1, 1),  "add R6, R1, R1    ; wrong path: flushed (in EX when beq is in MEM)"),
    (R("add", 7, 1, 1),  "add R7, R1, R1    ; wrong path: flushed (in ID)"),
    (R("add", 6, 2, 2),  "add R6, R2, R2    ; wrong path: flushed (in IF)"),
    (lw(6, 0, 0),        "lw  R6, 0(R0)     ; branch target; R6 = 5"),
    (beq(0, 0, 2),       "beq R0, R0, +2    ; always taken to index 17"),
    (lw(7, 0, 0),        "lw  R7, 0(R0)     ; wrong path, in EX when beq is in MEM"),
    (R("add", 7, 7, 7),  "add R7, R7, R7    ; wrong path, in ID: load-use stall in the SAME cycle as the flush"),
    (R("add", 7, 6, 2),  "add R7, R6, R2    ; branch target; R7 = 5 + 3 = 8"),
    (beq(0, 0, -1),      "HALT: beq R0, R0, -1"),
]

with open("tb/hazard_program.hex", "w") as f:
    for word, text in prog:
        f.write(f"{word:08x}\n")

for i, (word, text) in enumerate(prog):
    print(f"{i:2d}  {i*4:3d}  {word:08x}  {text}")
