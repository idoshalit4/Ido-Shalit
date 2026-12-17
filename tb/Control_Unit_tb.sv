`timescale 1ns/1ps

`include "Control_Unit.v"
module Control_Unit_tb_sv;
   

    logic [1:0] opcode;
    logic [2:0] funct;
    logic RegDst;
    logic ALUsrc;
    logic MemtoReg;
    logic RegWrite;
    logic MemRead;
    logic MemWrite;
    logic Branch;
    logic [2:0] ALUop;

    // Reference model: one function per output signal, each encoding its
    // row of the Control_Unit truth table (see MiniCPU_Defines.vh).
    function logic expected_RegDst(input [1:0] op, input [2:0] fn);
        case (op)
            2'b00:   expected_RegDst = 1'b1; // R-type
            default: expected_RegDst = 1'b0; // lw, sw, beq
        endcase
    endfunction

    function logic expected_ALUsrc(input [1:0] op, input [2:0] fn);
        case (op)
            2'b01:   expected_ALUsrc = 1'b1; // lw
            2'b10:   expected_ALUsrc = 1'b1; // sw
            default: expected_ALUsrc = 1'b0; // R-type, beq
        endcase
    endfunction

    function logic expected_MemtoReg(input [1:0] op, input [2:0] fn);
        case (op)
            2'b01:   expected_MemtoReg = 1'b1; // lw
            default: expected_MemtoReg = 1'b0;
        endcase
    endfunction

    function logic expected_RegWrite(input [1:0] op, input [2:0] fn);
        case (op)
            2'b00:   expected_RegWrite = 1'b1; // R-type
            2'b01:   expected_RegWrite = 1'b1; // lw
            default: expected_RegWrite = 1'b0; // sw, beq
        endcase
    endfunction

    function logic expected_MemRead(input [1:0] op, input [2:0] fn);
        case (op)
            2'b01:   expected_MemRead = 1'b1; // lw
            default: expected_MemRead = 1'b0;
        endcase
    endfunction

    function logic expected_MemWrite(input [1:0] op, input [2:0] fn);
        case (op)
            2'b10:   expected_MemWrite = 1'b1; // sw
            default: expected_MemWrite = 1'b0;
        endcase
    endfunction

    function logic expected_Branch(input [1:0] op, input [2:0] fn);
        case (op)
            2'b11:   expected_Branch = 1'b1; // beq
            default: expected_Branch = 1'b0;
        endcase
    endfunction

    function logic [2:0] expected_ALUop(input [1:0] op, input [2:0] fn);
        case (op)
            2'b00:   expected_ALUop = fn;      // R-type: passthrough
            2'b01:   expected_ALUop = 3'b000;  // lw: Add
            2'b10:   expected_ALUop = 3'b000;  // sw: Add
            2'b11:   expected_ALUop = 3'b001;  // beq: Subtract
            default: expected_ALUop = 3'b000;
        endcase
    endfunction

    //DUT
    Control_Unit dut (
        
        .opcode (opcode),
        .funct (funct),
        .RegDst (RegDst),
        .ALUsrc (ALUsrc),
        .MemtoReg (MemtoReg),
        .RegWrite (RegWrite),
        .MemRead (MemRead),
        .MemWrite (MemWrite),
        .Branch (Branch),
        .ALUop (ALUop)
    );

    initial begin
        $dumpfile("control_unit_waves.vcd");
        $dumpvars(0, Control_Unit_tb_sv);
        
         //system reset:
        opcode = 2'b0;
        funct = 3'b0;
        #10;

        $monitor("Time = %0t | opcode = %h | funct = %h | RegDst = %b | ALUsrc = %b | MemtoReg = %b | RegWrite = %b | MemRead = %b | MemWrite = %b | Branch = %b | ALUop = %b", $time, opcode, funct, RegDst, ALUsrc, MemtoReg, RegWrite, MemRead, MemWrite, Branch, ALUop);
        $monitoroff;   // stop printing every step; the loop below prints only on errors

        for (int op = 0; op<4; op++) begin
            for (int fn = 0; fn < 8; fn++) begin
                opcode = op;
                funct = fn;
                #10;
               
                if (RegDst !== expected_RegDst(op, fn) || ALUsrc !== expected_ALUsrc(op, fn) || MemtoReg !== expected_MemtoReg(op, fn) || RegWrite !== expected_RegWrite(op, fn) || MemRead !== expected_MemRead(op, fn) || MemWrite !== expected_MemWrite(op, fn) || Branch !== expected_Branch(op, fn) || ALUop !== expected_ALUop(op, fn)) begin
                    $display("ERROR: Test Failed for opcode = %b, funct = %b", opcode, funct);
                end
            end
        end

        $display("=== Control_Unit Tests Completed ===");
        $finish;
    end

endmodule