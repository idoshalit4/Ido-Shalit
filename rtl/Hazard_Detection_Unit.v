// Hazard_Detection_Unit.v - lecture 11, slides 12-16 (stall) and 26 (flush on taken).
//   stall : lw in EX and the instruction in ID reads its destination register
//   flush : the beq in MEM is taken -> cancel the 3 wrong-path instructions
module Hazard_Detection_Unit (
    input  [2:0] id_rs_addr,       // IF/ID.Rs
    input  [2:0] id_rt_addr,       // IF/ID.Rt
    input        id_MemRead,       // Control_Unit output (raw, before the bubble mux)
    input  [2:0] ex_rt_addr,       // ID/EX.Rt (destination of the lw)
    input        ex_MemRead,       // ID/EX.MemRead (the instruction in EX is a lw)
    input        PCSrc,            // taken branch, decided in MEM
    output       PCWrite,
    output       IF_IDWrite,
    output       IF_Flush,
    output       Bubble,
    output       EX_Flush
);

    // a lw in ID does not read its Rt (it writes it), so Rt is compared only
    // for the other instructions. Assumes lw is the only instruction with MemRead = 1.
    wire stall = ex_MemRead &&
                 (ex_rt_addr == id_rs_addr ||
                 (!id_MemRead && ex_rt_addr == id_rt_addr));

    assign PCWrite    = !stall || PCSrc;   // a taken branch beats the stall
    assign IF_IDWrite = !stall || PCSrc;
    assign IF_Flush   = PCSrc;             // wrong instruction in IF
    assign Bubble     = stall || PCSrc;    // bubble (stall) or wrong instruction in ID
    assign EX_Flush   = PCSrc;             // wrong instruction in EX

endmodule
