// Forwarding_Unit.v - lecture 11, slides 4-7.
// Decides where each ALU operand of the instruction in EX comes from.
//   00 -> Register File value (no hazard)
//   10 -> EX/MEM ALU result   (producer is 1 instruction ahead - newest, checked first)
//   01 -> MEM/WB write data   (producer is 2 instructions ahead)
module Forwarding_Unit (
    input  [2:0] ex_rs_addr,       // ID/EX.Rs
    input  [2:0] ex_rt_addr,       // ID/EX.Rt
    input  [2:0] mem_rd_addr,      // EX/MEM.WriteReg
    input        mem_RegWrite,     // EX/MEM.RegWrite
    input  [2:0] wb_rd_addr,       // MEM/WB.WriteReg
    input        wb_RegWrite,      // MEM/WB.RegWrite
    output reg [1:0] ForwardA,
    output reg [1:0] ForwardB
);

    always @(*) begin
        // operand A (Rs)
        if (mem_RegWrite && mem_rd_addr != 3'd0 && mem_rd_addr == ex_rs_addr)
            ForwardA = 2'b10;
        else if (wb_RegWrite && wb_rd_addr != 3'd0 && wb_rd_addr == ex_rs_addr)
            ForwardA = 2'b01;
        else
            ForwardA = 2'b00;

        // operand B (Rt) - same checks
        if (mem_RegWrite && mem_rd_addr != 3'd0 && mem_rd_addr == ex_rt_addr)
            ForwardB = 2'b10;
        else if (wb_RegWrite && wb_rd_addr != 3'd0 && wb_rd_addr == ex_rt_addr)
            ForwardB = 2'b01;
        else
            ForwardB = 2'b00;
    end

endmodule
