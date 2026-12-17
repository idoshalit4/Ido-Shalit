`timescale 1ns/1ps

`include "Forwarding_Unit.v"

// Exhaustive test: every combination of the 14 input bits (16384 cases),
// compared against a reference model written straight from lecture 11, slide 6.
module Forwarding_Unit_tb_sv;
    logic [2:0] ex_rs_addr, ex_rt_addr, mem_rd_addr, wb_rd_addr;
    logic       mem_RegWrite, wb_RegWrite;
    logic [1:0] ForwardA, ForwardB;
    int errors = 0;

    Forwarding_Unit dut (
        .ex_rs_addr(ex_rs_addr), .ex_rt_addr(ex_rt_addr),
        .mem_rd_addr(mem_rd_addr), .mem_RegWrite(mem_RegWrite),
        .wb_rd_addr(wb_rd_addr), .wb_RegWrite(wb_RegWrite),
        .ForwardA(ForwardA), .ForwardB(ForwardB)
    );

    function automatic logic [1:0] ref_fwd(input logic [2:0] src);
        if (mem_RegWrite && mem_rd_addr != 0 && mem_rd_addr == src) return 2'b10;  // newest first
        if (wb_RegWrite  && wb_rd_addr  != 0 && wb_rd_addr  == src) return 2'b01;
        return 2'b00;
    endfunction

    initial begin
        $display("== Starting Tests For Forwarding_Unit ==");

        // ---------- 1. directed cases ----------
        // no writer -> 00
        ex_rs_addr = 1; ex_rt_addr = 2; mem_rd_addr = 1; mem_RegWrite = 0; wb_rd_addr = 2; wb_RegWrite = 0;
        #1; if (ForwardA !== 2'b00 || ForwardB !== 2'b00) begin $display("ERROR no writer: A=%b B=%b", ForwardA, ForwardB); errors++; end
        // both stages write the same register -> EX/MEM (newest) wins
        mem_rd_addr = 3; mem_RegWrite = 1; wb_rd_addr = 3; wb_RegWrite = 1; ex_rs_addr = 3; ex_rt_addr = 3;
        #1; if (ForwardA !== 2'b10 || ForwardB !== 2'b10) begin $display("ERROR double hazard: A=%b B=%b", ForwardA, ForwardB); errors++; end
        // a write to R0 is never forwarded
        mem_rd_addr = 0; wb_rd_addr = 0; ex_rs_addr = 0; ex_rt_addr = 0;
        #1; if (ForwardA !== 2'b00 || ForwardB !== 2'b00) begin $display("ERROR R0: A=%b B=%b", ForwardA, ForwardB); errors++; end

        // ---------- 2. exhaustive ----------
        for (int v = 0; v < (1 << 14); v++) begin
            {ex_rs_addr, ex_rt_addr, mem_rd_addr, mem_RegWrite, wb_rd_addr, wb_RegWrite} = v[13:0];
            #1;
            if (ForwardA !== ref_fwd(ex_rs_addr) || ForwardB !== ref_fwd(ex_rt_addr)) begin
                $display("ERROR v=%h: A=%b (exp %b) B=%b (exp %b)", v, ForwardA, ref_fwd(ex_rs_addr), ForwardB, ref_fwd(ex_rt_addr));
                errors++;
            end
        end

        if (errors == 0) $display("=== Forwarding_Unit Tests PASSED ===");
        else             $display("=== Forwarding_Unit Tests FAILED: %0d errors ===", errors);
        $finish;
    end
endmodule
